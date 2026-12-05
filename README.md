# iphone-apps

Carter's own iPhone apps. Push to `main` → a free GitHub cloud Mac builds every app in `apps/` →
each build becomes a release (`build-N`) → `source.json` updates → SideStore on the phone shows the update.

## Layout
- `apps/<Name>/` one folder per app: `project.yml` (XcodeGen), `app.json` (name, bundle id, version), `Sources/`, `Assets.xcassets/`
- `tools/build_all.sh` builds every app into unsigned `.ipa` files (SideStore signs them with the free Apple ID)
- `tools/make_source.py` writes `source.json` (keeps every old version listed, newest first)
- `tools/new_app.py Name` makes a new blank white app folder
- `.github/workflows/build.yml` the robot that runs all of the above

## SideStore source URL
`https://raw.githubusercontent.com/<github-name>/iphone-apps2/main/source.json`

## Free Apple ID limits
3 sideloaded apps at once (SideStore is one of them), 7-day signing that SideStore renews by itself
while LocalDevVPN is connected. Repo must stay public so SideStore can download the builds.
App data never leaves the phone (Files > On My iPhone > <App>).

## His words (2026-12-04), for any future session
> give me a thing where i can basically just press buttons and its thw easiest foolproof guide ever to get me into this app.
> i give you permission to do whatever you need/think would make this easiest and most easy to modify and create and like
> most open-ended capability wise. but setup should be dead simple but dont sacrifice a single thing in terms of quality or
> capability or scope. for now just a blank white app with like... idk. a task/checklist type thing with confetti when i mark
> something off and it strikes off. basically just anylist. this is just for me to do some chores when i get home so ditch
> the techbro slop that assumed anyone else would be using it, like, no prose or bragging in the app lmao, be super quick it
> dont need to be fancy in the slightest

> no need for extensive testing be quick pls
