# JSM Ledger — Cloud setup

JSM Ledger now supports a shared workspace model backed by Supabase: email/password authentication, shared customer and visit records, salesperson attribution, and an admin area for inviting staff and setting roles.

## 1. Create the Supabase backend

1. Create a Supabase project.
2. In **SQL Editor**, run the complete `supabase/schema.sql` file.
3. In **Authentication → Providers**, enable Email. Configure email confirmation as desired.
4. Copy the Project URL and the **publishable/anon key** from Project API settings into `supabase-config.js`.
   - Never put a `service_role` or secret key in this browser app or GitHub.
5. Upload `index.html` and `supabase-config.js` to the web root of your HTTPS website. Keep both files together.

## 2. First admin and shared staff

- Open the site and create your first account. From the setup screen, create the business workspace; its creator becomes the workspace admin.
- In **Admin**, invite staff using their email address. They sign up with that same email and are automatically added to your workspace.
- Admins can promote staff to admin or demote admins to staff. Workspace records are protected with Supabase Row Level Security.

## Data and access

Customers and ledger visits are in the cloud database and are shared across workspace members. Each visit stores its timestamp and the authenticated user who entered it. Admin access controls membership and roles. The SQL enables Row Level Security and grants access only to workspace members.

Back up your database as part of your Supabase project operations. This is a starter application; configure Supabase email delivery, domain redirects, database backups, and your business's privacy/retention practices before relying on it for production accounting.

## Local development

Use a local static server or HTTPS host and open the site. Browser module imports and Supabase Auth redirects require a served origin; opening the HTML directly from `file://` is not supported.
