import { uploadService } from './src/modules/upload/upload.service';

async function check() {
  const url = await uploadService.getS3SignedUrl('661c46ae-aa44-4a75-9db0-c10f58923ecb-aadhaar_front.jpg');
  console.log(url);
}
check();
