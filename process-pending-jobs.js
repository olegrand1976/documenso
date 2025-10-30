const { PrismaClient } = require('@prisma/client');
const nodemailer = require('nodemailer');

const prisma = new PrismaClient();

async function processJobs() {
  console.log('🔍 Recherche des jobs PENDING...');

  const jobs = await prisma.backgroundJob.findMany({
    where: { status: 'PENDING', name: 'Send Confirmation Email' },
    orderBy: { submittedAt: 'asc' },
  });

  console.log(`📋 Trouvé ${jobs.length} job(s)`);

  if (jobs.length === 0) {
    console.log('❌ Aucun job à traiter');
    return;
  }

  // Créer le transporter SMTP
  const transporter = nodemailer.createTransport({
    host: process.env.NEXT_PRIVATE_SMTP_HOST || 'mailserver',
    port: parseInt(process.env.NEXT_PRIVATE_SMTP_PORT) || 1025,
    secure: false,
    ignoreTLS: true,
  });

  for (const job of jobs) {
    console.log(`\n🔧 Traitement du job ${job.id}...`);
    console.log(`   Payload:`, JSON.stringify(job.payload, null, 2));

    try {
      // Récupérer les données utilisateur depuis le payload
      const email = job.payload.email;

      if (!email) {
        console.log('❌ Email manquant dans le payload');
        continue;
      }

      const user = await prisma.user.findUnique({ where: { email } });

      if (!user) {
        console.log(`❌ Utilisateur non trouvé pour ${email}`);
        continue;
      }

      console.log(`👤 Utilisateur: ${user.email}`);

      // Récupérer ou créer un token de vérification
      // L'identifier doit être 'confirmation-email' pour Documenso (USER_SIGNUP_VERIFICATION_TOKEN_IDENTIFIER)
      const IDENTIFIER = 'confirmation-email';

      let verificationToken = await prisma.verificationToken.findFirst({
        where: {
          identifier: IDENTIFIER,
          userId: user.id,
        },
      });

      if (!verificationToken) {
        // Créer un nouveau token comme Documenso le fait
        const crypto = require('crypto');
        const token = crypto.randomBytes(20).toString('hex');
        const secondaryId = `email-verification-${user.id}-${Date.now()}`;

        verificationToken = await prisma.verificationToken.create({
          data: {
            token,
            secondaryId,
            identifier: IDENTIFIER, // Identifier correct pour Documenso
            userId: user.id,
            expires: new Date(Date.now() + 1 * 60 * 60 * 1000), // 1 heure (comme Documenso)
            completed: false,
          },
        });
      }

      // Le lien doit être /verify-email/{token} et non /verify-email?token=...
      const verifyUrl = `${process.env.NEXT_PUBLIC_WEBAPP_URL}/verify-email/${verificationToken.token}`;

      console.log(`🔗 URL de vérification: ${verifyUrl}`);

      // Envoyer l'email
      await transporter.sendMail({
        from: `${process.env.NEXT_PRIVATE_SMTP_FROM_NAME || 'Documenso'} <${process.env.NEXT_PRIVATE_SMTP_FROM_ADDRESS || 'noreply@documenso.local'}>`,
        to: user.email,
        subject: 'Confirm your email for Documenso',
        html: `
          <!DOCTYPE html>
          <html>
          <head>
            <meta charset="utf-8">
            <title>Confirm your email</title>
          </head>
          <body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333;">
            <div style="max-width: 600px; margin: 0 auto; padding: 20px;">
              <h2 style="color: #2563eb;">Welcome to Documenso!</h2>
              <p>Thank you for signing up. Please confirm your email address by clicking the button below:</p>
              <div style="margin: 30px 0;">
                <a href="${verifyUrl}" style="background-color: #2563eb; color: white; padding: 12px 30px; text-decoration: none; border-radius: 5px; display: inline-block;">Confirm Email</a>
              </div>
              <p style="color: #666; font-size: 14px;">Or copy and paste this URL into your browser:</p>
              <p style="color: #666; font-size: 12px; word-break: break-all;">${verifyUrl}</p>
              <hr style="margin: 30px 0; border: none; border-top: 1px solid #eee;">
              <p style="color: #999; font-size: 12px;">This link will expire in 24 hours.</p>
            </div>
          </body>
          </html>
        `,
        text: `Welcome to Documenso!\n\nPlease confirm your email by visiting: ${verifyUrl}\n\nThis link will expire in 24 hours.`,
      });

      console.log('✅ Email envoyé avec succès!');

      // Marquer le job comme complété
      await prisma.backgroundJob.update({
        where: { id: job.id },
        data: {
          status: 'COMPLETED',
          completedAt: new Date(),
        },
      });

      console.log('✅ Job marqué comme COMPLETED');
    } catch (error) {
      console.log('❌ Erreur:', error.message);

      // Marquer le job comme FAILED
      await prisma.backgroundJob.update({
        where: { id: job.id },
        data: {
          status: 'FAILED',
          retried: { increment: 1 },
        },
      });
    }
  }
}

processJobs()
  .then(async () => {
    console.log('\n✅ Traitement terminé');
    await prisma.$disconnect();
    process.exit(0);
  })
  .catch(async (err) => {
    console.error('\n❌ Erreur globale:', err);
    await prisma.$disconnect();
    process.exit(1);
  });
