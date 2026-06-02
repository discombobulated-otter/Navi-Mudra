import crypto from 'crypto';
import { env } from '../config/env';

const ALGORITHM = 'aes-256-cbc';

// Derive a 32-byte key from JWT_ACCESS_SECRET using SHA-256
const ENCRYPTION_KEY = crypto
  .createHash('sha256')
  .update(env.JWT_ACCESS_SECRET)
  .digest();

/**
 * Encrypts a string using AES-256-CBC.
 * Returns the IV and ciphertext combined as "iv:encryptedData" in hex format.
 */
export function encrypt(text: string | null | undefined): string | null {
  if (!text) return text ?? null;
  
  // If the text looks like it's already encrypted (i.e. contains exactly one colon and hex chars), skip encryption.
  // This is a basic check to prevent double encryption.
  if (/^[a-f0-9]{32}:[a-f0-9]+$/i.test(text)) {
    return text;
  }

  try {
    const iv = crypto.randomBytes(16);
    const cipher = crypto.createCipheriv(ALGORITHM, ENCRYPTION_KEY, iv);
    
    let encrypted = cipher.update(text, 'utf8', 'hex');
    encrypted += cipher.final('hex');
    
    return `${iv.toString('hex')}:${encrypted}`;
  } catch (error) {
    console.error('Encryption error:', error);
    return text; // Fallback to raw text if encryption fails (though it shouldn't)
  }
}

/**
 * Decrypts a string that was encrypted by the `encrypt` function.
 */
export function decrypt(text: string | null | undefined): string | null {
  if (!text) return text ?? null;
  
  // If it doesn't match our "iv:ciphertext" format, assume it's plaintext
  if (!text.includes(':')) {
    return text;
  }
  
  const textParts = text.split(':');
  if (textParts.length !== 2) {
      return text;
  }
  
  try {
    const iv = Buffer.from(textParts[0], 'hex');
    const encryptedText = Buffer.from(textParts[1], 'hex');
    
    // Ensure IV is exactly 16 bytes for aes-256-cbc
    if (iv.length !== 16) {
        return text;
    }
    
    const decipher = crypto.createDecipheriv(ALGORITHM, ENCRYPTION_KEY, iv);
    
    let decrypted = decipher.update(encryptedText);
    decrypted = Buffer.concat([decrypted, decipher.final()]);
    
    return decrypted.toString('utf8');
  } catch (error) {
    console.error('Decryption error:', error);
    // If decryption fails (e.g. wrong key, corrupted data), return the original text
    // Or we could return a masked string, but returning the original is safer if it wasn't encrypted.
    return text; 
  }
}
