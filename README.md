# Sales Ledger

A mobile-first sales ledger app for small businesses. Includes a dashboard, customer statements, sales and payment entry, date-filtered reports, CSV export, and shareable statements.

## Run the demo

Open `index.html` in a modern browser. No build step or installation is required.

### Demo login

- Email: `demo@salesledger.in`
- Password: `ledger123`

The app starts with sample Indian customer and transaction data. Data is saved in browser `localStorage` on that device. Use the avatar at the top right to sign out.

## Features

- INR dashboard totals and latest transactions
- Add customers with opening balances
- Add sales or received payments; entry total updates from quantity × unit price
- Customer search, balance-due/settled filters, and individual statements
- Chronological customer transaction history with automatic net balances
- Share statements using the device share sheet or copy-to-clipboard
- Date-filtered reports and CSV downloads
- Confirmation before deleting ledger entries
- Responsive bottom navigation for mobile

## Important security and data note

This is a front-end demonstration. The sample email/password check is **not secure authentication**: the app has no server, user accounts, access controls, or cloud backup. Ledger data is stored unencrypted in the browser's local storage and is only available in that browser/device. Do not enter real or sensitive business/customer records until a secure backend and real authentication (for example, Supabase Auth with database row-level security) are configured. For production, also configure backups and access policies.
