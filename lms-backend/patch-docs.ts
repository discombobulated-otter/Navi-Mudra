import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();

async function patch() {
    const profiles = await prisma.kYCProfile.findMany({ include: { documents: true } });
    for (const p of profiles) {
        if (p.userPhotoUrl) {
            const hasPhoto = p.documents.some(d => d.documentType === 'Live Photograph');
            if (!hasPhoto) {
                await prisma.kYCDocument.create({
                    data: { kycProfileId: p.id, documentType: 'Live Photograph', documentUrl: p.userPhotoUrl, filename: 'photo.jpg', verificationStatus: 'pending', reuploadRequired: false }
                });
            }
        }
        if (p.digitalSignatureUrl) {
            const hasSig = p.documents.some(d => d.documentType === 'Digital Signature');
            if (!hasSig) {
                await prisma.kYCDocument.create({
                    data: { kycProfileId: p.id, documentType: 'Digital Signature', documentUrl: p.digitalSignatureUrl, filename: 'signature.png', verificationStatus: 'pending', reuploadRequired: false }
                });
            }
        }
    }
    console.log("Patch complete");
}
patch();
