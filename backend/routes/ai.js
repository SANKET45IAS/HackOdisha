const express = require("express");
const router = express.Router();
const { GoogleGenerativeAI } = require("@google/generative-ai");
const History = require("../models/History");  // <-- make sure you have this model
const User = require("../models/User");

const genAI = new GoogleGenerativeAI(process.env.GEMINI_API_KEY);
const model = genAI.getGenerativeModel({ model: process.env.GEMINI_MODEL });

// POST /api/ai/generate
router.post("/generate", async (req, res) => {
  try {
    const { userId, context, tone, variants } = req.body;

    // 1. Get last 5 messages from DB (conversation context)
    let pastMessages = [];
    if (userId) {
      pastMessages = await History.find({ userId })
        .sort({ createdAt: -1 })
        .limit(5);
    }

    // 2. Build chat context string
    const historyText = pastMessages
      .reverse()
      .map((m) => `${m.role}: ${m.text}`)
      .join("\n");

    const prompt = `
You are an AI that suggests short chat replies.

Conversation so far:
${historyText}

Now the user writes: "${context}"

Generate ${variants || 3} different replies in a ${tone || "Casual"} tone.
Return them as a JSON array of strings.
`;

    // 3. Call Gemini
    const result = await model.generateContent(prompt);
    let text = result.response.text();

    // Try parsing JSON
    let suggestions;
    try {
      suggestions = JSON.parse(text);
    } catch (e) {
      // fallback: split by lines
      suggestions = text.split("\n").filter((l) => l.trim() !== "");
    }

    // 4. Save to history
    if (userId) {
      await History.create({ userId, role: "user", text: context });
      await History.create({ userId, role: "ai", text: JSON.stringify(suggestions) });
    }

    res.json({ suggestions });
  } catch (err) {
    console.error("AI error:", err);
    res.status(500).json({ error: "Failed to generate suggestions" });
  }
});

module.exports = router;
