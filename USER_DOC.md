# User Guide

This guide explains how to use the website, step by step.
You do not need to know how to code.

## 1. What is this?

This project runs a **WordPress website** on your computer.
WordPress is a tool to create a website and write blog posts.

Behind the scenes, three parts work together:

- a **web server**, which shows the website to your browser,
- **WordPress**, which builds the pages,
- a **database**, which stores the posts, users and settings.

You do not need to manage these parts one by one: one command starts
them all, and another one stops them all.

Two user accounts are ready to use:

- **akosaca**: the administrator. Can change everything on the website.
- **yazar**: an author. Can only write and publish posts.

## 2. Start and stop the website

Open a terminal in the project folder and type one of these commands:

- **`make`** starts the website.
  The first time, it can take a few minutes.
- **`make down`** stops the website.
  Your posts and settings are **kept**.
  Type `make` again to start it with everything as you left it.
- **`make re`** deletes **everything** (posts, users, settings) and
  installs a brand new, empty website.
  It asks for your computer password. Use it only if you really want
  to start over.

If the computer restarts, the website starts again by itself.

## 3. Open the website

1. Open your web browser.
2. Go to **https://akosaca.42.fr**
3. The browser shows a warning like *"Your connection is not private"*.
   This is normal for this project. Click **Advanced**, then
   **Proceed to akosaca.42.fr**.
4. The website opens.

To manage the website (write posts, change settings, manage users),
go to **https://akosaca.42.fr/wp-admin** and log in.

## 4. User names and passwords

### Where to find them

- **User names** are written in the file `srcs/.env`.
- **Passwords** are in the `secrets` folder, one file per password:

| File                    | Password of                     |
|-------------------------|---------------------------------|
| `wp_admin_password.txt` | the administrator (`akosaca`)   |
| `wp_user_password.txt`  | the author (`yazar`)            |
| `db_password.txt`       | the database (used internally)  |
| `db_root_password.txt`  | the database administrator      |

Keep these files private. Never share them or upload them online.

### Change a password

1. Log in at **https://akosaca.42.fr/wp-admin**
2. In the menu on the left, click **Users**, then **Profile**.
3. Scroll down to **New Password** and enter the new one.
4. Click **Update Profile**.

Then write the new password in the matching file in the `secrets`
folder, so you do not lose it.

Note: changing a file in the `secrets` folder alone does **not** change
the password. Those files are only read when the website is installed
for the first time.

## 5. Check that everything works

### Is the website running?

In the terminal, type:

```bash
make ps
```

You should see three lines (`mariadb`, `wordpress`, `nginx`), each one
with the word **Up** or **running**.

If one of them is missing, the website does not work correctly.

### Something is wrong?

Try these steps in order:

1. Stop and start the website again: `make down`, then `make`.
2. Wait one minute, then open the website again.
3. If it still does not work, type `make logs` and send the result to
   the person who installed the project.