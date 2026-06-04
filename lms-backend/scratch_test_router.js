const express = require('express');
const app = express();
const router = express.Router();

router.get('/:id', (req, res) => res.send('matched /:id'));
router.get('/:id/suggest-rate', (req, res) => res.send('matched /:id/suggest-rate'));

app.use('/manager/applications', router);

const req = { url: '/manager/applications/123/suggest-rate', method: 'GET' };
app.handle(req, {
  send: (msg) => console.log(msg)
});
