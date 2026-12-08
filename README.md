# Deploy and Host Immich on Railway

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/deploy/immich-server?referralCode=sLjDXb&utm_medium=integration&utm_source=button&utm_campaign=immich)

[Immich](https://github.com/immich-app/immich) is a self-hosted photo and video library, an open-source alternative to Google Photos: back up your phone automatically with the Immich mobile apps, browse a timeline, albums and a map, share albums with links, and find pictures by what is in them or who is in them. This template runs the official Immich images (pinned) with Immich's own Postgres, Valkey for the job queue, the machine learning service, and an administrator account created for you on the first boot.

## About Hosting Immich

- **Yours from the first second.** A fresh Immich makes whoever signs up first its administrator. Here the administrator is created from `IMMICH_ADMIN_EMAIL` and the generated `IMMICH_ADMIN_PASSWORD` on a private port before the public one opens, and the setup endpoint is switched off for good. There is no public sign-up: the administrator adds users.
- **Four services.** Immich (web app, API and background jobs), Machine-Learning (smart search, face recognition, OCR), Postgres with Immich's VectorChord extension, and Valkey. Photos, videos, thumbnails and the database live on Railway volumes, so they survive redeploys and upgrades.
- **Works without machine learning.** If the Machine-Learning service has too little memory it stays idle with a message instead of being killed in a loop; Immich treats it as unavailable, and uploads, the timeline and albums keep working.
- **A clear page instead of a crash loop.** If the admin login is missing, the volume isn't attached, the database can't be reached, or the Immich service has less than about 1 GB of memory, the service shows a page that says what to fix and starts nothing.

## Common Use Cases

- Automatic phone backup for a family, with each person's library private and shared albums where you want them
- Moving off Google Photos or iCloud Photos to storage you control
- A searchable archive of scanned or old photos: search by content, faces and text in the picture
- Sharing event albums with friends through links, without making them sign up

## Dependencies for Immich Hosting

- Postgres with VectorChord (included, Immich's own image)
- Valkey (included)
- Immich machine learning (included)

### Deployment Dependencies

- [Immich on GitHub](https://github.com/immich-app/immich)
- [Immich documentation](https://docs.immich.app)
- [Template source on GitHub](https://github.com/two-workspaces/immich)

### Implementation Details

**Sign in.** Wait for the first deploy to finish (the first boot sets up the database, a few minutes), open the Immich service's domain, and log in with `IMMICH_ADMIN_EMAIL` and `IMMICH_ADMIN_PASSWORD` from the service's **Variables** tab. Change the password in **Account Settings**: editing the variable later has no effect.

**Mobile apps.** Install Immich from the App Store or Google Play, enter the service's domain as the server URL (`https://…up.railway.app`), and turn on backup.

**Add users.** As the administrator, open **Administration > Users > Create user**. Set a storage quota per user there if you like.

**Storage.** Everything you upload lands on the Immich service's volume, at original size, plus thumbnails and transcoded videos (roughly 10–20% more). Railway volumes are limited by plan (0.5 GB on Free, 5 GB on Hobby until you grow the volume, more on Pro), and storage is billed per GB, so a large library is the main cost. Grow the volume in the service's **Settings** before it fills up.

**Resources.** RESOURCES_PLACEHOLDER

Notes and limits:

- Back up the Postgres and Immich volumes before upgrades: Railway volumes aren't a portable backup. Immich also writes nightly database dumps to `/data/backups` on its own volume.
- Email notifications need SMTP settings in **Administration > Settings > Notifications**. Railway opens outbound SMTP on the Pro plan only.
- Each template update pins a newer Immich release. Database migrations run on the next boot. Read Immich's release notes before a major version.
- Immich is AGPL-3.0. This template's wrapper files are MIT. This template is not affiliated with the Immich project or FUTO.

## Why Deploy Immich on Railway?

Railway is a singular platform to deploy your infrastructure stack. Railway will host your infrastructure so you don't have to deal with configuration, while allowing you to vertically and horizontally scale it.

By deploying Immich on Railway, you are one step closer to supporting a complete full-stack application with minimal burden. Host your servers, databases, AI agents, and more on Railway.
