# NOM Mini App

The TypeScript frontend lives in `frontend/`. Rails serves the Mini App at
`/` and the API at `/api` on the same origin.

## Run locally

Put `NOM_DATABASE_PASSWORD` in your local `.env`. Add `TELEGRAM_BOT_TOKEN` for
Telegram sign-in. Set `TELEGRAM_BOT_USERNAME` and, for a named Mini App,
`TELEGRAM_MINI_APP_SHORT_NAME` to generate invitation links.

```sh
set -a
source ./.env
set +a
podman compose up -d
bundle install
bin/rails db:prepare
npm ci
npm run build
bin/rails server
```

In BotFather, point the Mini App URL at the public HTTPS address of the Rails
server. Opening `http://localhost:3000` directly shows the Telegram launch
prompt. In the Mini App, the language picker is in Profile. Menu names and
descriptions are displayed as saved in the family's catalog.

## Checks

`npm test` builds the frontend and runs the TypeScript logic tests with Node.
`bin/rails test` runs the backend suite against the local test database.

