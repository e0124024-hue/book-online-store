This README explains how to install Git (if missing) and push this project to a GitHub repository using the provided helper script `install-git-and-push.ps1`.

Pre-flight checks
- Internet access is required to download the Git for Windows installer.
- You may need administrative rights to install Git.
- When pushing to GitHub over HTTPS you will be prompted for credentials (use a Personal Access Token (PAT) if your account has 2FA enabled).

Automatic script (recommended):
1. Open PowerShell as Administrator.
2. Run (replace the repo URL with yours):

```powershell
PowerShell -ExecutionPolicy Bypass -File .\install-git-and-push.ps1 -RepoUrl "https://github.com/e0124024-hue/book-online-store.git"
```

The script will:
- Check for `git` on PATH.
- If missing, download and run the Git for Windows installer (requests elevation).
- Initialize the repo (if not already), add & commit files, add the specified remote, and attempt to push.

Manual steps (if you prefer):
1. Install Git for Windows: https://git-scm.com/download/win
2. Restart PowerShell/VS Code.
3. Run these commands from the project root:

```powershell
git --version
git init
git add .
git commit -m "Initial commit"
git remote add origin https://github.com/e0124024-hue/book-online-store.git
# If your remote default branch is 'main':
git branch -M main
git push -u origin main
# Or if remote expects 'master':
# git branch -M master
# git push -u origin master
```

Troubleshooting
- If the installer fails to download, download Git manually and run the installer, then re-run the manual git commands above.
- If push fails due to authentication, create a Personal Access Token (PAT) on GitHub and use it as the password.
- If you prefer SSH push, configure SSH keys on your machine and use the SSH remote URL instead of HTTPS.

Contact
If you want, paste any terminal errors here and I'll help you resolve them.