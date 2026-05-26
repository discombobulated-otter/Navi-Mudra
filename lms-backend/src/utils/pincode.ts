import { Router } from "express";

const utilityRouter = Router();

utilityRouter.get('/pincode/:code', async (req, res) => {
  const { code } = req.params;

  if (!/^\d{6}$/.test(code)) {
    return res.status(400).json({ error: 'Invalid pincode. Must be 6 digits.' });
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

    return res.status(404).json({ error: 'Pincode not found' });
  } catch (err) {
    console.error('Pincode lookup error:', err);
    return res.status(500).json({ error: 'Failed to lookup pincode' });
  }
});

export default utilityRouter;