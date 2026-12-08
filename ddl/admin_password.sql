-- Sets the admin password from the LARPSHOP_ADMIN_PASSWORD value in .env.
-- The password itself is never stored in the repo.
USE orders;
UPDATE customer SET password = N'$(AdminPw)' WHERE userid = 'admin';
