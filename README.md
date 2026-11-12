# Scuffed Sabers

*(plz dont sue beat saber)*

A Beat Saber style rhythm game you can play with phones you already own. One phone sits in a cheap Cardboard-style holder and is your headset. Two more phones are your controllers. Everything runs in the phone browsers, so there is nothing to install on them, and it works on both Android and iPhone.

When I was a kid I really wanted a VR headset to play Beat Saber, but they cost way too much. I had a drawer full of old phones though, and I figured a phone could be the screen and two other phones could be the controllers. It took a while, but this is that idea, finally built.

It is a hobby project and it is rough in places. Expect some tuning.

> Not affiliated with or endorsed by Beat Saber or Beat Games. This is a fan project. No Beat Saber assets are used. The built-in song is generated in code, and maps for your own songs are generated from the audio.

**Built with AI.** Most of the code was written with Claude Sonnet 5.5 (Medium) from Anthropic, through a long back and forth conversation where I described what I wanted, tested it, and asked for changes.

## What it does

- Phone headset with a split-screen stereo view and head tracking from the phone's gyro
- Phone controllers: tilt and swing the phone like a saber, and the top edge is the blade
- Blocks with arrows, like the real game. You have to cut in the direction the arrow points
- Four difficulties: Easy, Normal, Hard, Expert
- Add your own songs. Drop in an MP3 and it builds a separate beat map for that song
- Health bar, combo, multiplier and accuracy display
- A lightshow that reacts to the music
- Three toggles: loop the song until you lose, no fail, and no arrows
- Block height setting, so it works for kids, adults and people sitting down
- Play on a PC or on a phone: a VR headset or Cardboard box with two half screens, a phone propped up as one big screen, or a normal computer screen. Phones are always the controllers
- Solo mode, if you only have one controller

## What you need

- A computer (Mac, Windows or Linux) on your home WiFi. It runs a small server that passes the controller data to the headset
- Something to show the game: a phone (in a Cardboard-style holder, or just propped up as a screen) or a computer screen
- One or two phones for controllers
- Every phone on the same WiFi as the computer

## Ways to play

You can play on either a PC or a phone. Your other phones are always the controllers. When you open the `/headset` address you choose where you will play:

| Choice | What it is |
|---|---|
| On a phone, then **Two half screens** | The full VR setup. Put the phone in a VR headset or Cardboard box, and turning your head looks around |
| On a phone, then **One big screen** | No headset. Prop the phone up and play like a normal game. Tap the screen for menus, double-tap to pause |
| **On a PC** | A normal computer screen with mouse and keyboard |

## How to start

### 1. Install Node.js (one time)

Go to [nodejs.org](https://nodejs.org), download the **LTS** version and run the installer. The default options are fine. On a Mac with Homebrew you can run `brew install node` instead.

### 2. Get the project

Click the green **Code** button on GitHub, choose **Download ZIP**, and unzip it somewhere easy like your Desktop. If you use git you can clone it instead.

### 3. Start the server

**Mac**
- Double-click `start-mac.command`. The first time, macOS may say it can't verify the file. Right-click it, choose **Open**, then **Open** again.
- When macOS asks if `node` can accept incoming network connections, click **Allow**. The phones can't connect without it.
- Or use Terminal: right-click the folder, choose **New Terminal at Folder**, then run `npm install` (first time only) and `node server.js`.

**Windows**
- Double-click `start-windows.bat`.
- Or open PowerShell in the folder and run `npm install` (first time only) and `node server.js`.

A window stays open and prints something like this:

```
Headset phone:     https://192.168.1.50:8443/headset
Controller phones: https://192.168.1.50:8443/controller
```

Leave that window open while you play. If it prints several addresses, use the one that matches your home WiFi (usually starts with `192.168.1.` or `192.168.0.`). The others are virtual adapters. On a Mac, `ipconfig getifaddr en0` shows your WiFi address.

### 4. Open it on the phones

Type the addresses into each phone's browser.

**Make sure you type `https://` at the start.** If you leave it off, or the browser quietly switches it to `http://`, you will get an error that says the site **"didn't send any data"** (ERR_EMPTY_RESPONSE). The server only speaks https, so it has to start with `https://`.

- **The phone or PC that shows the game:** open the `/headset` address. Pick **On a phone** and then either **Two half screens** (for a VR headset or Cardboard box, so slide the phone in sideways after you tap) or **One big screen** (no holder). If you would rather use a computer, pick **On a PC**.
- **Each controller phone:** open the `/controller` address and choose **LEFT** or **RIGHT**.

Each phone will show a certificate warning the first time. That is expected. The server makes its own certificate, and phones only give you the motion sensors on https pages. Accept it:
- iPhone: tap **Show Details**, then **visit this website**
- Android: tap **Advanced**, then **Proceed**

### 5. Allow motion access

The headset and controller pages need the phone's motion sensors. When the phone asks if the site can use **Motion & Orientation** data, tap **Allow** (on some versions the button says **Yes**).

**If you tapped "Don't Allow" by mistake:**

*iPhone (Safari)*
1. Swipe the Safari tab away and quit Safari completely.
2. Open the address again and tap the button on the page. It asks again.
3. If it still won't ask, go to Settings, then Apps, then Safari, then **Clear History and Website Data** (on older iOS: Settings, then Safari). Then reopen the page.

*Android (Chrome)*
1. Tap the icon at the left of the address bar, then **Permissions** (or **Site settings**).
2. Find **Motion sensors** and set it to **Allow**.
3. Reload the page.

If the controllers connect but nothing moves, this is almost always the cause.

## How to play

| Action | How |
|---|---|
| Hold a controller | Like a flashlight. The top edge of the phone is the saber |
| Click in menus | Aim the saber at a button, then tap the controller screen |
| Recenter | Face forward, point both controllers straight ahead, hold a controller screen for 1 second |
| Pause or resume | Double-tap a controller screen |
| Hit a block | Match the color (red is left, blue is right) and swing through it in the direction of the arrow |

You need at least one controller connected before START works.

The flow is: START, set your block height with the slider (aim up for higher, down for lower), then pick a difficulty and a song.

**Arrows.** Cut within about 60 degrees of the arrow. A dot means any direction. The wrong color or the wrong direction counts as a bad cut, which breaks your combo and costs health. Easy only uses up and down cuts. Normal adds a few sideways ones. Hard and Expert add diagonals.

**Health.** It starts at 60%. Hits add a little, misses and bad cuts take some away. At zero the song ends.

**Modes.** The MODES button on the song list has three toggles, and they are remembered:

| Mode | What it does |
|---|---|
| Loop song | The song repeats until you run out of health |
| No fail | No health bar. The song plays to the end even if you miss everything |
| No arrows | Plain blocks with a dot. Cut them any direction |

Loop and No fail together make an endless practice mode. Quit from the pause menu.

**Solo mode.** If only one controller is connected when you start a song, every block uses that controller's color and you only get one block at a time.

## Adding your own songs

1. From a computer or any phone on the same WiFi, open `https://YOUR-IP:8443/songs`. The **+ ADD SONG** button in the game shows the address too.
2. Drop in MP3 files (m4a, wav, ogg and flac work as well).
3. The page listens to each song in your browser and builds a map for it in all four difficulties. Kick drums become low blocks, bright sounds become high blocks, and the pitch decides which lane. Quiet parts get fewer blocks.
4. Go back to the song list in the game and the new song is there.

Songs are saved in the `songs` folder next to `server.js`. You can delete them from the `/songs` page. Only add music you have the right to use. Songs under about 6 minutes work best on a phone.

## PC mode

No holder or third phone? Open the `/headset` address in Chrome or Safari on your computer and choose **On a PC**. You get a normal on-screen view and the phones still work as controllers.

| Key | Action |
|---|---|
| Mouse and click | Use the menus |
| Space | Back to the song list after a song |
| P or double-click | Pause or resume |
| R | Recenter |
| F | Fullscreen |

## One big screen on a phone

If you don't have a VR holder, choose **On a phone** and then **One big screen**. The phone shows one normal full-screen view, landscape works best.

- Tap a menu button on the screen to click it (you can also aim a controller at it)
- Double-tap the screen to pause or resume
- Tap the screen on the end card to go back to the song list
- There is no head tracking in this mode, so point the controllers at the screen. If the sabers look off, hold a controller screen for 1 second to recenter

## Settings

You can add options to the headset address, for example `https://192.168.1.50:8443/headset?ipd=0.062&fov=90&bpm=100`

| Option | Default | What it does |
|---|---|---|
| `ipd` | `0.064` | Distance between the two eye views, in meters |
| `fov` | `85` | Field of view |
| `bpm` | `110` | Speed of the built-in song |

Health numbers and difficulty settings are constants near the top of `public/headset.js` if you want to change them.

## Running it with Docker (optional)

1. Open `docker-compose.yml` and set `HOST_IP` to your computer's WiFi address.
2. Run `docker compose up --build`.
3. Open the printed addresses on the phones.

Your songs are kept in a Docker volume, so they survive restarts.

## Troubleshooting

**The page just keeps loading on the phone.** Your computer's firewall is probably blocking the port. On Windows, open PowerShell as Administrator and run:
```
New-NetFirewallRule -DisplayName "Scuffed Sabers" -Direction Inbound -Protocol TCP -LocalPort 8443 -Action Allow -Profile Any
```
On a Mac, allow `node` when it asks, or check System Settings, Network, Firewall. Also make sure the phone is on the same WiFi and not mobile data or a guest network, since guest networks often block devices from talking to each other.

**"Didn't send any data" error.** The address needs to start with `https://`.

**Controllers connect but nothing moves.** Motion access was denied. See the fix in step 5.

**Sabers point the wrong way, or the view drifts.** Recenter: face forward, point the controllers forward, and hold a controller screen for 1 second. Phone sensors drift a bit over time, so you may need to do it again.

**I picked the wrong screen type.** Reload the `/headset` page and choose again.

**The START button is greyed out.** No controller is connected. Open `/controller` on a phone and pick a hand.

**iPhone headset is not fullscreen.** Safari can't make web pages fullscreen on iPhone. Use Share, then **Add to Home Screen**, and open it from the home screen.

**The address changed.** Your computer got a new IP. Restart the server and use the new address (you will need to accept the certificate warning again).

**The headset phone stutters.** The lightshow draws a lot for an older phone. If that happens, open an issue with the phone model and I'll look at adding a low-lights option.

## Known limits

- Hand position is estimated from the phone's rotation using an arm model. It is not real position tracking
- No lens distortion correction yet, so the view is a flat split screen
- Browsers can't read the volume buttons, so tapping the screen is the click
- Beat maps are made automatically from the audio. They are decent but not hand-made
- The server has no login. Keep it on your home network and don't expose it to the internet

## Ideas for later

- Camera based hand tracking with markers on the controller screens
- Lens distortion correction
- Smarter beat maps (sections, bombs, walls)
- More lightshow styles
- A native Android version that needs no computer

## How it works

`server.js` serves the pages over https and passes WebSocket messages between the phones. The controller phones send their rotation about 60 times a second. The headset page (`public/headset.js`, built on three.js) draws the stereo view, runs the game, and sends vibration back to the controllers. Beat maps are made by `public/analyze.js`, which finds the onsets in the audio and picks the strongest ones for each difficulty. The lightshow is in `public/lights.js`.

## Using my code

I'm fine with anyone using, copying or changing this code, as long as you credit me (MKLitTech). Keep the credit and the `LICENSE` file with it. It is under the MIT license, which says the same thing in legal words.

## A note for Beat Saber and Beat Games

Scuffed Sabers is a small, free fan project made for fun and for learning. It is not affiliated with Beat Saber or Beat Games, and it doesn't use any of their code, music, art or other assets.

If you own Beat Saber, or speak for the people who do, and you want this project taken down, just contact me at **mklittechbusiness@outlook.com** and I will happily take it down. No hard feelings.

## License

MIT. See the [LICENSE](LICENSE) file.
