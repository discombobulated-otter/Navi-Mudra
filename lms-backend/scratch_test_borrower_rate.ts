import 'dotenv/config';
import { generateAccessToken } from './src/utils/jwt';
const token = generateAccessToken({ userId: '11111111-1111-1111-1111-111111111111', role: 'borrower', image: '', name: 'test', email: 'test@test.com' });
console.log(token);
