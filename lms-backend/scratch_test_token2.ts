import 'dotenv/config';
import { generateAccessToken } from './src/utils/jwt';
const token = generateAccessToken({ userId: '00000000-0000-0000-0000-000000000000', role: 'manager', image: '', name: 'test', email: 'test@test.com' });
console.log(token);
