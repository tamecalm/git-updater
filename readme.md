# Git Mass Updater

A robust CLI tool designed to update multiple Git repositories simultaneously. Optimized for **Termux** and Linux environments, it features a responsive centered UI, enterprise-grade logging, and fault tolerance.

![Bash](https://img.shields.io/badge/Language-Bash-4EAA25?style=for-the-badge&logo=gnu-bash&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Termux%20%7C%20Linux-blue?style=for-the-badge)

## ✨ Key Features

* **🎨 UI:** Responsive, centered dashboard that adapts to any screen size (perfect for mobile/Termux).
* **🛡️ Enterprise Safety:**
    * **Smart Locking:** Prevents multiple instances from running simultaneously.
    * **Auto-Stash:** Automatically stashes uncommitted changes before updating and pops them after.
    * **Network Resilience:** Pauses execution if internet is lost and resumes automatically when reconnected.
* **⚡ Automated Hooks:** Detects `go.mod` or `package.json` and runs `go mod tidy` or install commands automatically.
* **📊 Reporting:**
    * Detailed logs stored in `logs/`.
    * Telegram notifications for update summaries.
    * JSON reports generated for external parsing.
* **🔄 Self-Healing:**
    * Remote branch pruning (`git fetch --prune`).
    * Branch enforcement (ensures you are on `main`).
    * Self-update mechanism to keep the script itself up to date.
