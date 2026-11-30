# Ask Caboodle — how your data is handled

*Draft for Constance to review before it goes to customers (G8). Lines marked **[check]** need a confirmation before publishing.*

Ask Caboodle answers questions about your Caboodle data in plain English. To do that, it uses an AI model from Anthropic (Claude). This page explains what leaves Caboodle, what never does, who can see your questions, and how long things are kept.

## What Ask Caboodle sends to the AI

For each question, Caboodle sends Anthropic's API:
- **Your question** and the earlier questions and answers in the same conversation (up to 20 questions per conversation).
- **Caboodle's own instructions and data dictionary**: a description of Caboodle's tables and business rules. This is the same for every customer and holds no customer data.
- **The results of the database queries Ask Caboodle runs for your question**: the rows the AI needs to answer (at most 50 rows at a time; long text is cut short). These are figures and names from your own data, such as products, retailers, stores, shipments and promotions.
- **Which kinds of data your brand has** (for example "shipments and promotions, no SPINS item rankings"), so the AI doesn't suggest data you don't have.

## What never leaves Caboodle

- **Email addresses and phone numbers.** They can't be read by Ask Caboodle at all. Any typed into notes or comments are replaced with "[email]" or "[phone]" before the AI sees the text.
- **Passwords, sign-in tokens, distributor logins and other credentials.** Ask Caboodle's database login can't read them.
- **Files** you uploaded (only data already imported from them).
- **Other organizations' data.** The database itself only lets Ask Caboodle read the rows your organization may see, for the brands and modules your access includes. This is enforced by the database for every query, not just by the AI's instructions.

## Web search (only when you turn it on)

If someone starts a conversation with **"Search the web"**, the AI may run up to 3 public web searches per question. Only the search words leave Caboodle: the AI is told to use public words only (category, brand, retailer and competitor names) and never your figures, plans, promotions or people. Every search is logged with the answer. Web search can be switched off for the whole platform.

## How Ask Caboodle reads your data

- It can only **read**. It uses a separate read-only database login with a 15-second limit per query, and it can't change anything in Caboodle.
- It reads only what you can see on your own screens, for the brands and modules your role gives you.
- Figures for promotions come from the same calculator as Caboodle's promotion screens.

## Who can see your questions and answers

- **You** can see your own conversations, and delete them.
- **Caboodle's platform administrators** can see questions and answers when someone marks an answer as wrong ("thumbs down"), when the AI couldn't answer, or when a figure couldn't be checked. They use this to fix and improve answers.
- **Your organization's admins** see how many questions each member asked and how many credits they used, but not the questions themselves.
- Caboodle does **not** use your questions or data to train any AI model.
- A question Caboodle's administrators check and approve may be reused as a worked example that helps answer similar questions, with your organization's names and figures taken out.

## What Anthropic does with the data

- Anthropic processes the data to produce the answer, under its commercial terms for API customers. Under those terms, Anthropic does not use API inputs or outputs to train its models. **[check: confirm against Anthropic's current commercial terms and privacy policy before publishing]**
- Anthropic keeps API data for a limited period for safety and abuse monitoring, then deletes it. **[check: the current retention period in Anthropic's terms]**
- Processing happens in the United States. **[check: confirm region and whether customers need a data-processing addendum]**

## How long Caboodle keeps things

- **Conversations** stay in Caboodle until you delete them. A deleted conversation is removed permanently after the platform's purge period (30 days by default).
- **Usage records** (counts of questions and credits) are kept for billing and support.

## Turning it off

Ask Caboodle is a module. Your organization's access to it can be switched off at any time by Caboodle's platform administrators, and it is off for any organization that doesn't have the module.

## Questions

Contact Caboodle support. **[check: the contact address]**
