import 'dotenv/config';
import { generateAccessToken } from './src/utils/jwt';
const token = generateAccessToken({ userId: '6f7d8926-97b0-4167-852d-c684e5bf719d', role: 'borrower', image: '', name: 'test', email: 'test@test.com' });
console.log(token);
