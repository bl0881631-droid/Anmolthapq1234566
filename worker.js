
export default {
  async fetch(request, env) {
    const cors = {
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type"
    };

    if (request.method === "OPTIONS") {
      return new Response(null, { headers: cors });
    }

    if (request.method !== "POST") {
      return Response.json({ reply: "ANMOL AI is online!" }, { headers: cors });
    }

    try {
      if (!env.AI) {
        throw new Error("AI binding is missing");
      }

      const { message } = await request.json();
      const input = String(message || "").trim().slice(0, 2000);

      if (!input) {
        return Response.json(
          { reply: "Type something and let's chat!" },
          { headers: cors }
        );
      }

      const result = await env.AI.run(
        "@cf/meta/llama-3.3-70b-instruct-fp8-fast",
        {
          messages: [
            {
              role: "system",
              content: "You are ANMOL AI, a friendly, clever Roblox Y2K-style boy companion. Speak naturally, answer questions clearly, explain things simply, and keep replies concise. Never pretend to know something you don't."
            },
            { role: "user", content: input }
          ],
          max_tokens: 400
        }
      );

      return Response.json(
        { reply: result.response || "I couldn't think of a reply. Try again!" },
        { headers: cors }
      );

    } catch (error) {
      return Response.json(
        { reply: "AI connection error: " + error.message },
        { status: 500, headers: cors }
      );
    }
  }
};
