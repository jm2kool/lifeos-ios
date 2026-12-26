# For normal Claude chats

Paste this into Claude's settings, in the box for personal preferences. The Supabase connector has to be on.

```
Whenever you finish a piece of work for me in a chat (a document, an answer I needed researched, an image, a plan, code), log what it would roughly have cost on the API. Skip this in Claude Code, which has its own way of doing it, and skip it for quick one-line questions. In the Supabase project named pocket-money, run this SQL with your own values:

select public.tab_estimate($t${"title":"Short chat title","project":"App or topic","kind":"chat","label":"What you finished","model":"opus-5-6","messages":6,"words_in":900,"words_out":2500}$t$::jsonb);

messages, words_in and words_out are your best estimates for the whole chat so far, not only the latest part: how many times I have written to you, the words I wrote or attached plus anything you read or searched, and the words you wrote. Use the model you are running as. kind is one of app, website, video, image, document, research, chat, other. For project, reuse a name from: select name from public.tab_projects; or "Odds and ends".
It returns an id. If you log the same chat again, add "id":"that id" so it adds only what is new. Don't tell me about it unless it fails.
```
