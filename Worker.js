export default {
  async fetch(request, env) {
    if (request.method !== "POST") return Response.json({ reply: "ANMOL AI is online!" });
    try {
      const { message, history = [] } = await request.json();
      if (!message) return Response.json({ error: "No message" }, { status: 400 });
      const past = history.slice(-16)
        .filter(m => m.role === "user" || m.role === "assistant")
        .map(m => ({ role: m.role, content: String(m.content).slice(0, 1500) }));
      const out = await env.AI.run("@cf/meta/llama-3.3-70b-instruct-fp8-fast", {
        messages: [
          { role: "system", content: "You are ANMOL, a friendly AI companion inside a Roblox game. Answer any normal question helpfully and clearly, in the user's language. Keep it short unless asked for detail. Keep it family friendly. Say so when you don't know." },
          ...past,
          { role: "user", content: String(message).slice(0, 2000) }
        ],
        max_tokens: 500
      });
      return Response.json({ reply: out.response });
    } catch (e) {
      return Response.json({ error: String(e) }, { status: 500 });
    }
  }
};
