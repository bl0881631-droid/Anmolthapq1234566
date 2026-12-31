
export default {
  async fetch(request) {
    const cors = {
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type"
    };

    if (request.method === "OPTIONS") {
      return new Response(null, { headers: cors });
    }

    if (request.method !== "POST") {
      return Response.json(
        { reply: "ANMOL AI is online!" },
        { headers: cors }
      );
    }

    try {
      const { message } = await request.json();
      const input = String(message || "").toLowerCase().trim();

      if (!input) {
        return Response.json(
          { reply: "Type something and let's chat!" },
          { headers: cors }
        );
      }

      let reply;

      if (/^(hi|hello|hey)\b/.test(input)) {
        reply = "Yo! What's up? ANMOL AI is online!";
      } else if (input.includes("who are you")) {
        reply = "I'm ANMOL AI, your Y2K cyber companion!";
      } else if (input.includes("how are you")) {
        reply = "Running at 100%! Ready to explore Roblox with you.";
      } else if (input.includes("roblox")) {
        reply = "Roblox mode activated! What are we playing today?";
      } else if (input.includes("your name")) {
        reply = "ANMOL AI ◆ That's my name!";
      } else if (input.includes("joke")) {
        reply = "Why did the Roblox avatar cross the road? To get to the next checkpoint!";
      } else if (input.includes("bye")) {
        reply = "Later! ANMOL AI will be here when you return.";
      } else if (input.includes("cool")) {
        reply = "Y2K style never goes out of fashion!";
      } else if (input.includes("thank")) {
        reply = "Anytime! That's what your cyber companion is here for.";
      } else {
        const replies = [
          "That's interesting! Tell me more.",
          "Hmm, I see! What happened next?",
          "Okay, let's explore that idea!",
          "Interesting topic! Got anything else to share?",
          "I'm listening! What's your next thought?",
          "That's a cool thought. Let's talk more!"
        ];

        reply = replies[Math.floor(Math.random() * replies.length)];
      }

      return Response.json({ reply }, { headers: cors });

    } catch (error) {
      return Response.json(
        { reply: "Oops! I couldn't process that message." },
        { status: 400, headers: cors }
      );
    }
  }
};
