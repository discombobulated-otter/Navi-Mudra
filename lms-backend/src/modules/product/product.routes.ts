import { Router } from 'express';
import { productController } from './product.controller';
import { authenticate } from '../../middlewares/auth.middleware';

const router = Router();

// Retrieve all active products
router.get('/', authenticate, productController.getProducts);

export default router;
