# App Review: third-party AI consent (Guidelines 5.1.1(i) and 5.1.2(i))

## Before you resubmit

1. **Publish the updated Privacy Policy and Terms.** Review checks the live page at https://key-brain.vercel.app/privacy. The updated files are `Website/privacy/index.html` and `Website/terms/index.html`.
2. **Check OpenAI's 30-day retention.** The app and the policy say OpenAI may keep API text for up to 30 days to check for abuse, because that is OpenAI's default. If your OpenAI organization has Zero Data Retention, this line can be removed.
3. **Upload a new build** with the new consent screen, and select it for the resubmission.
4. **Check App Privacy in App Store Connect** (App Privacy section):
   - Data type: Other User Content
   - Used for: App Functionality
   - Not linked to the user
   - Not used for tracking

   Declare this because Google and OpenAI may keep the text for a limited time to detect abuse.

## Reply to paste in the Resolution Center

> Hello,
>
> Thank you for the review. We have updated Key Brain so it clearly identifies the third-party AI services that receive user data, and it asks for the user's permission before anything is sent.
>
> **What changed in the app**
>
> - A new "Allow AI processing?" screen appears before any text can be sent. It has a separate card, with the service's logo, for each service that can receive the text. Each card says what the service does, where the text goes, and what happens to it, and links to that company's data terms:
>   - Key Brain AI (our server), which runs on OpenAI's GPT models. We don't store the text or use it for training.
>   - OpenAI, through the OpenAI API (GPT models), for Key Brain AI and for users who add their own ChatGPT key
>   - Google, through the Gemini API, only for users who add their own Gemini key
>
>   The screen also explains:
>   - What is sent: the text the user is working on, a copied message (only when they tap Reply, Simplify or Translate), and the chosen tool and its options. No name, email, contacts or device ID is sent.
>   - When it is sent: only when the user uses an AI tool.
>   - How it is used: only to create the result. It isn't stored by us, and it isn't used to train models.
> - The user must tap "I agree" to allow this. Until then, no text is sent to any AI service:
>   - In the app, AI tools show the same screen.
>   - In the keyboard extension, AI tools are locked with a message that names Google Gemini and OpenAI ChatGPT. Typing still works.
> - Users who allowed AI processing in an earlier version are asked again with the new screen.
> - Users can change their choice at any time in Settings → Privacy → AI processing.
>
> **Where to find it**
>
> - On first launch, after the short introduction.
> - In Settings → Privacy → AI processing.
> - When an AI tool is used before the user has agreed.
>
> **Privacy Policy**
>
> Our Privacy Policy (https://key-brain.vercel.app/privacy), sections 1, 2, 6 and 7, now identifies:
>
> - what data the app collects;
> - how it is collected;
> - all uses of that data;
> - that it is shared with OpenAI (OpenAI API), and with Google (Gemini API) only when the user adds their own Gemini key;
> - that OpenAI handles it under API terms that give the same or equal protection.
>
> Thank you.
