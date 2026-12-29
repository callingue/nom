# README

This README would normally document whatever steps are necessary to get the
application up and running.

Things you may want to cover:

* Ruby version

* System dependencies

* Configuration

* Database creation

* Database initialization

* How to run the test suite

* Services (job queues, cache servers, search engines, etc.)

* Deployment instructions

* ...
## NOM Mini App

Build the frontend with `npm ci` and `npm run build`, then serve it with `bin/rails server`.
The Mini App opens at `/` and calls the Rails API on the same origin. Configure
`TELEGRAM_BOT_TOKEN` on the Rails server and point the bot's Mini App URL at
the public HTTPS address of the app to sign in through Telegram.

