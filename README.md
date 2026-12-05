# Quest Fit

A no-judgement fitness app that turns your health into a character sheet: Constitution, Strength, Agility, Stamina and Wisdom, scored 1 to 100 where 50 is average. 15-minute calisthenics workouts, a plate-style meal logger, weekly weigh-ins and measurable quests.

Open the GitHub Pages link in Safari on iPhone, tap Share, then **Add to Home Screen**. Data is saved on your phone first. Create an account (username and password) in Progress > Settings to sync it to the cloud and use it on any phone. There's no password reset, so a backup code (Progress > Settings > Backup code) is still a good extra copy.

## Accounts

Accounts use Supabase (project `Quest-Fit-Accounts`). Usernames are stored as hidden `@users.questfit.invalid` addresses with email confirmation turned off. Each account has one row in `public.saves`, protected by row-level security so users can only read and write their own. The database setup lives in `supabase/schema.sql`. The publishable key in `index.html` is meant to be public.
