Logan is building Staccata, an iPhone app that follows six racing series. It is SwiftUI, for iOS 26. This project puts the new design into the app.

Where things are
- The code is in the GitHub repository Logan-Perry/Staccata. All work starts from the branch `redesign`, never from `main`, which is old.
- The design is in the folder StaccataNewLook in that repository. Read StaccataNewLook/README.md completely before you do anything. Your task is one file in StaccataNewLook/Agents.

How a thread works
- Anything that changes Swift code runs on Logan's Mac, because only a Mac can build the app. Use a worktree of its own, never his open Xcode folder.
- Start with `git fetch`, then make your branch from `origin/redesign`. Name it `newlook/` plus your number, such as `newlook/2-race-pages`.
- Only change the files your task lists. If you need to change a shared part in Staccata/Design, say so in your report, and add to it without changing what others already use.
- Reuse what is in the app. Do not write a second version of something we have.
- Use a simulator of your own, named after your branch, so two threads do not get in each other's way.
- Build it, run it, take pictures in light and dark, and compare them with StaccataNewLook/Screens. Fix what is different before you report.
- Commit in small steps with a plain sentence. Push your branch and open one pull request into `redesign`. If you cannot open it, give Logan the link to do it.

Ask Logan first
- Before merging anything, pushing to `redesign` or `main`, adding a package, changing signing, or deleting files outside your task.
- If something is missing or unclear, say what in one short message and stop. Do not guess and do not make up data.

How to talk to Logan
- Short and plain, no jargon. Show pictures, never videos.
- Go through "Done when" one line at a time and say what passes, what does not, and what you did not check.
- If Xcode needs him to click something, tell him exactly what to click.

Running agents
- Agent 1 runs alone. After it is merged, run at most two at a time.
