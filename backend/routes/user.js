const express = require('express');
const router = express.Router();
const User = require('../models/User');
const History = require('../models/History');

router.post('/register', async (req, res) => {
  const { name, email } = req.body;
  if (!email) return res.status(400).json({ error: 'email required' });
  try {
    let user = await User.findOne({ email });
    if (!user) {
      user = new User({ name, email });
      await user.save();
    }
    res.json(user);
  } catch (err) {
    res.status(500).json({ error: 'failed', details: err.message });
  }
});

router.post('/settings', async (req, res) => {
  const { userId, tone } = req.body;
  try {
    const user = await User.findById(userId);
    if (!user) return res.status(404).json({ error: 'user not found' });
    user.tonePreference = tone;
    await user.save();
    res.json(user);
  } catch (err) { res.status(500).json({ error: err.message }); }
});

router.post('/history', async (req, res) => {
  try {
    const { userId, context, suggestions = [], tone } = req.body;
    const h = new History({ user: userId, context, suggestions, tone });
    await h.save();
    res.json(h);
  } catch (err) { res.status(500).json({ error: err.message }); }
});

router.get('/:id/history', async (req, res) => {
  try {
    const rows = await History.find({ user: req.params.id }).sort({ createdAt: -1 }).limit(50);
    res.json(rows);
  } catch (err) { res.status(500).json({ error: err.message }); }
});

module.exports = router;
