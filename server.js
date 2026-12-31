
const http = require("http");

const KEY = process.env.OPENAI_API_KEY;
const MODEL = process.env.OPENAI_MODEL || "gpt-4.1-mini";
const chats = new Map();

if (!KEY) throw new Error("Set OPENAI_API_KEY first");

http.createServer(async (req, res) => {
  res.setHeader("Access-Control-Allow-Origin", "*");
  res.setHeader("Access-Control-Allow-Methods", "POST, OPTIONS");
  res.setHeader("Access-Control-Allow-Headers", "Content-Type");

  if (req.method === "OPTIONS") {
    res.writeHead(204);
    return res.end();
  }

  if (req.method !== "POST" || req.url !== "/chat") {
    res.writeHead(404);
    return res.end("Not found");
  }

  try {
    let raw = "";
    for await (const chunk of req) {
      raw += chunk;
      if (raw.length > 12000) throw new Error("Too large");
    }

    const body = JSON.parse(raw);
    const session = String(body.session || "default").slice(0, 80);
    const message = String(body.message || "").trim().slice(0, 2000);

    if (!message) throw new Error("Empty message");

    const history = chats.get(session) || [];

    const input = [
      ...history,
      { role: "user", content: message }
    ];

    const api = await fetch(
      "https://api.openai.com/v1/responses",
      {
        method: "POST",
        headers: {
          "Authorization": `Bearer ${KEY}`,
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          model: MODEL,
          instructions:
            "You are Anmol's friendly Y2K Roblox NPC. " +
            "Speak casually, be helpful, and keep answers concise. " +
            "You can discuss Roblox, games, coding and everyday topics.",
          input
        })
      }
    );

    const data = await api.json();

    if (!api.ok) {
      throw new Error(data.error?.message || "AI request failed");
    }

    const reply = data.output_text || "I couldn't form a reply.";

    chats.set(session, [
      ...input,
      { role: "assistant", content: reply }
    ].slice(-20));

    res.writeHead(200, {
      "Content-Type": "application/json"
    });

    res.end(JSON.stringify({ reply }));

  } catch (e) {
    res.writeHead(400, {
      "Content-Type": "application/json"
    });
    res.end(JSON.stringify({ error: e.message }));
  }
}).listen(process.env.PORT || 3000, "0.0.0.0");
