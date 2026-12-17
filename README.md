# Matter-Craft

Modpack based on HBM for Minecraft 1.12.2.

## Import into Prism Launcher

Do not use **Code → Download ZIP** for Prism import. GitHub's source ZIP is not a CurseForge modpack archive.

1. Open the repository's **Actions** tab and select the latest successful **Build Prism import archive** run.
2. Download the `Matter-Craft-1.0.9-Prism` artifact and extract the downloaded artifact ZIP.
3. In Prism Launcher choose **Add Instance → Import** and select `Matter Craft 1.0.9 - Prism.zip` from the extracted files.

The import archive uses a CurseForge manifest. Prism downloads HBM Nuclear Tech Community Edition from CurseForge (project `1312314`, file `8022349`); the rest of the pack is bundled as overrides. The GitHub Actions artifact is rebuilt on pushes to `main` and is retained for 30 days.