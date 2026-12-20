# Installing Harfi

Harfi turns Lebanese Arabizi (`kifak, shu 3am ta3mel?`) into Arabic (كيفك، شو عم تعمل؟) as you type, in any app. Everything happens on your Mac: nothing you type is sent anywhere.

Use an Apple silicon Mac (M1 or later) with macOS 14 or later. Allow about 2 GB of free space for the download and installation.

## 1. Install

1. [Download Harfi.dmg](https://github.com/AmmarMohanna/arabizi-keyboard/releases/latest/download/Harfi.dmg) and open it.
2. Double-click **Install Harfi**.
3. Click **Install** or **Update**. If macOS asks to add the keyboard, click **Allow**.
4. Choose **Harfi** from the input menu. Type `kifak` and press Return to get كيفك.

Apple has not notarized this installer. If macOS cannot verify the developer, first check that you trust the download. Then use **System Settings → Privacy & Security → Open Anyway**. [Apple’s instructions](https://support.apple.com/en-us/102445) explain when this option is available.

You can eject the disk image when Harfi is ready. The DMG includes the model, so installation works offline.

### Terminal option

Open **Terminal** (press ⌘Space, type Terminal, press Enter), paste this line and press Enter:

```bash
curl -fsSL https://raw.githubusercontent.com/AmmarMohanna/arabizi-keyboard/main/scripts/install_harfi.sh | bash
```

It installs Harfi and turns it on, then downloads its model (808 MB). You can type while it downloads: until the model arrives, Harfi uses its rules, which are less accurate, and its window shows how far the download has got. If your connection drops, it carries on where it stopped; if you close Terminal, run the same line again and it resumes.

## 2. Turn it on (once)

The installer turns Harfi on: macOS asks you to allow it once, so click **Allow**. If you don't, the installer opens Keyboard settings, where you can turn it on by hand:

1. Open **System Settings → Keyboard**, and under **Text Input** click **Edit…** next to Input Sources.
2. Click **+**, choose **Arabic**, select **Harfi**, and click **Add**.
3. If Harfi is not in the list, log out and back in once, then try again.

## 3. Use it

1. Switch to Harfi with **Ctrl+Space** (or the input menu in the menu bar).
2. Type in Arabizi. A small box above your text shows the Arabic as you go.
3. Press **Enter**: your text becomes Arabic. Press **Enter** again to send.

| To | Press |
|---|---|
| Fix a word before converting | **↑**, then ← → to choose the word and a number to pick its spelling |
| Fix a word right after converting | **⌥Tab** |
| Get your Latin text back | **⌘Z** right after converting |
| Keep the text as typed | **Esc** |

A word with a dashed line under it is probably wrong: **↑** starts on it.

The **Harfi** items in the input menu open the settings, the words Harfi has learned from your fixes, and this help.

## Updating

Open the latest [Harfi.dmg](https://github.com/AmmarMohanna/arabizi-keyboard/releases/latest/download/Harfi.dmg) and click **Update**. The update keeps your saved words and settings. If you use the Terminal command, it reuses a matching cached model.

## Removing

```bash
curl -fsSL https://raw.githubusercontent.com/AmmarMohanna/arabizi-keyboard/main/scripts/install_harfi.sh | bash -s -- --uninstall
```

Then remove Harfi from Input Sources (**−**). The words you taught it stay on your Mac until you choose **Forget all my words** in Harfi's window before removing it.

## Questions

**Is it safe?** Harfi converts on your Mac with a model that runs in a sandbox with no network access. It keeps only the single words you correct, encrypted, for 30 days, so your spelling comes first next time. Password fields are never touched.

**Something does not work.** Switch to another keyboard with Ctrl+Space and back. If typing feels stuck, choose another input source from the menu bar. Check the [latest release](https://github.com/AmmarMohanna/arabizi-keyboard/releases/latest) for updates.

---

Built with Llama: the conversion model is a fine-tune of Llama 3.2 1B Instruct, licensed under the Llama 3.2 Community License (see [NOTICE](../NOTICE)).
