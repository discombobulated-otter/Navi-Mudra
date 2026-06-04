import { Router } from "express";
import { ApiError } from "./ApiError";
import { HTTP_CODES } from "../constants/http-codes";
import { logger } from "../config/logger";

const utilityRouter = Router();

utilityRouter.get('/pincode/:code', async (req, res, next) => {
  const { code } = req.params;

  if (!/^\d{6}$/.test(code)) {
    return next(new ApiError(HTTP_CODES.BAD_REQUEST, 'Invalid pincode. Must be exactly 6 digits.'));
  }

  try {
    const response = await fetch(
      `https://api.postalpincode.in/pincode/${code}`
    );
    const data = await response.json();

    if (
      Array.isArray(data) &&
      data[0]?.Status === 'Success' &&
      data[0]?.PostOffice?.length
    ) {
      const office = data[0].PostOffice[0];
      return res.json({
        city: office.District || '',
        state: office.State || '',
        country: office.Country || 'India',
      });
    }

    return next(new ApiError(HTTP_CODES.NOT_FOUND, 'Pincode not found. Please check the pincode and try again.'));
  } catch (err) {
    logger.warn({ err }, 'Pincode lookup failed');
    return next(new ApiError(HTTP_CODES.INTERNAL_SERVER_ERROR, 'Failed to lookup pincode. Please try again later.'));
  }
});

export default utilityRouter;