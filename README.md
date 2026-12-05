# Quest Fit

A no-judgement fitness app that turns your health into a character sheet: Constitution, Strength, Agility, Stamina and Wisdom, scored 1 to 100 where 50 is average. 15-minute calisthenics workouts, a plate-style meal logger, weekly weigh-ins and measurable quests.

Open the GitHub Pages link in Safari on iPhone, tap Share, then **Add to Home Screen**. Data is saved on your phone first. Create an account (username and password) in Settings to sync it to the cloud and use it on any phone. When you create the account you pick and answer 3 recovery questions. **Forgot password?** on the log-in screen asks one at random; 3 wrong answers moves to the next question, and missing all 3 locks resets for an hour.

**Friends:** Settings > Friends shows your friend code. Tap **Invite a friend** to send a link, or have them type the code. Friends can compare only the five character stats (Constitution, Strength, Agility, Stamina, Wisdom), never meals, workouts or weight.

## Accounts

Accounts use Supabase (project `Quest-Fit-Accounts`). Usernames are stored as hidden `@users.questfit.invalid` addresses with email confirmation turned off. Each account has one row in `public.saves`, protected by row-level security so users can only read and write their own. The database setup lives in `supabase/schema.sql` (saves) and `supabase/social.sql` (friends, shared stats, and recovery questions). Recovery answers are stored as bcrypt hashes, and the question order is picked at random on the server. The publishable key in `index.html` is meant to be public.
