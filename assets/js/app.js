// If you want to use Phoenix channels, run `mix help phx.gen.channel`
// to get started and then uncomment the line below.
// import "./user_socket.js"

// You can include dependencies in two ways.
//
// The simplest option is to put them in assets/vendor and
// import them using relative paths:
//
//     import "../vendor/some-package.js"
//
// Alternatively, you can `npm install some-package --prefix assets` and import
// them using a path starting with the package name:
//
//     import "some-package"
//
// If you have dependencies that try to import CSS, esbuild will generate a separate `app.css` file.
// To load it, simply add a second `<link>` to your `root.html.heex` file.

// Include phoenix_html to handle method=PUT/DELETE in forms and buttons.
import "phoenix_html"
// Establish Phoenix Socket and LiveView configuration.
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"
import {hooks as colocatedHooks} from "phoenix-colocated/nerdminerrace"
import topbar from "../vendor/topbar"

const audioPrefs = {
  load() {
    try {
      if (localStorage.getItem("race-audio-v") !== "2") {
        localStorage.setItem("race-sound", "on")
        localStorage.setItem("race-effects", "on")
        localStorage.setItem("race-audio-v", "2")
      }
      return {
        music: localStorage.getItem("race-sound") !== "off",
        effects: localStorage.getItem("race-effects") !== "off",
      }
    } catch (_error) {
      return {music: true, effects: true}
    }
  },
  save(music, effects) {
    localStorage.setItem("race-sound", music ? "on" : "off")
    localStorage.setItem("race-effects", effects ? "on" : "off")
    localStorage.setItem("race-audio-v", "2")
  },
}

const themeAudio = {
  audio: null,
  signature: "",
  playing: "",
  starting: "",
  trackIndex: 0,
  tracks: [],
  armed: false,
  arm() {
    if (this.armed) return
    this.armed = true
    document.addEventListener("pointerdown", (event) => {
      if (event.target.closest("[data-music-toggle]")) return
      const stage = document.getElementById("race-stage")
      if (!stage || !audioPrefs.load().music) return
      const link = event.target.closest("a[data-tracks]")
      const raw = link ? link.dataset.tracks : stage.dataset.tracks
      this.continue((raw || "").split("|").filter(Boolean))
    }, true)
  },
  boot() {
    this.arm()
    const stage = document.getElementById("race-stage")
    if (!stage || !audioPrefs.load().music) return
    this.continue((stage.dataset.tracks || "").split("|").filter(Boolean))
  },
  continue(tracks) {
    const signature = tracks.join("|")
    if (!signature) return
    const audio = this.ensureAudio()
    if (this.signature === signature) {
      audio.muted = false
      audio.volume = 1
      if (audio.paused && !audio.ended) audio.play().catch(() => {})
      return
    }
    this.tracks = tracks.slice()
    this.signature = signature
    this.trackIndex = 0
    this.playCurrent()
  },
  ensureAudio() {
    if (this.audio) return this.audio
    for (const node of document.querySelectorAll("audio")) {
      node.pause()
      node.removeAttribute("src")
    }
    const audio = new Audio()
    audio.preload = "auto"
    audio.addEventListener("timeupdate", () => {
      if (!audio.duration || audio.loop) return
      const left = audio.duration - audio.currentTime
      if (left < 1.5) audio.volume = Math.max(left / 1.5, 0)
    })
    audio.addEventListener("ended", () => {
      if (audio.loop || this.audio !== audio) return
      this.trackIndex = (this.trackIndex + 1) % this.tracks.length
      this.playCurrent()
    })
    this.audio = audio
    return audio
  },
  playCurrent() {
    const tracks = this.tracks
    if (tracks.length === 0) return
    const audio = this.ensureAudio()
    const signature = this.signature
    const next = tracks[this.trackIndex % tracks.length]
    audio.loop = tracks.length === 1
    audio.muted = false
    audio.volume = 1
    const absolute = new URL(next, window.location.href).href
    if (audio.src === absolute && !audio.paused && !audio.ended) {
      this.playing = signature
      this.starting = ""
      return
    }
    if (audio.src !== absolute) audio.src = next
    this.starting = signature
    audio.play().then(() => {
      if (this.audio !== audio || this.signature !== signature) return
      this.playing = signature
      this.starting = ""
      audio.muted = false
      audio.volume = 1
    }).catch(() => {
      if (this.starting === signature) this.starting = ""
    })
  },
  stop() {
    this.signature = ""
    this.playing = ""
    this.starting = ""
    this.tracks = []
    this.trackIndex = 0
    if (!this.audio) return
    this.audio.pause()
    this.audio.volume = 0
  },
}

const RaceAudio = {
  mounted() {
    this.el.addEventListener("click", (event) => this.onClick(event))
    themeAudio.arm()
    this.apply(true)
    this.handleEvent("remember-miner", ({address}) => {
      if (address) localStorage.setItem("race-miner", address)
    })
    const saved = localStorage.getItem("race-miner")
    if (saved && this.el.dataset.screen === "race") {
      this.pushEvent("select", {address: saved})
    }
  },
  updated() {
    this.apply(false)
  },
  apply(force) {
    const prefs = audioPrefs.load()
    this.music = prefs.music
    this.effects = prefs.effects
    this.syncToggles()
    if (!this.music) {
      themeAudio.stop()
      return
    }
    const tracks = this.tracks()
    if (!force && themeAudio.signature && themeAudio.signature !== tracks.join("|")) return
    themeAudio.continue(tracks)
  },
  onClick(event) {
    const music = event.target.closest("[data-music-toggle]")
    if (music) {
      event.preventDefault()
      this.music = !this.music
      audioPrefs.save(this.music, this.effects)
      this.syncToggles()
      if (this.music) themeAudio.continue(this.tracks())
      else themeAudio.stop()
      return
    }
    const link = event.target.closest("a[data-tracks]")
    if (link && this.music) {
      themeAudio.continue(link.dataset.tracks.split("|").filter(Boolean))
    }
  },
  syncToggles() {
    this.syncToggle("[data-music-toggle]", this.music)
  },
  syncToggle(selector, on) {
    const toggle = this.el.querySelector(selector)
    if (!toggle) return
    toggle.setAttribute("aria-pressed", on ? "true" : "false")
    const state = toggle.querySelector(".switch-state")
    if (state) state.textContent = on ? "On" : "Off"
  },
  tracks() {
    return (this.el.dataset.tracks || "").split("|").filter(Boolean)
  },
}

const towerMove = "transform 2s cubic-bezier(0.22, 1, 0.36, 1)"

const TimingTower = {
  mounted() {
    this.tokens = new WeakMap()
    this.places = this.snapshot()
  },
  beforeUpdate() {
    this.places = this.snapshot()
  },
  updated() {
    const previous = this.places || new Map()
    const moves = []

    for (const row of this.rows()) {
      const before = previous.get(row.id)
      if (!before) continue
      const layout = this.layoutTop(row)
      if (Math.abs(layout - before.layout) < 0.5) continue
      moves.push({row, delta: before.visual - layout})
    }

    this.places = this.snapshot()
    if (moves.length === 0) return
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      for (const {row} of moves) this.park(row)
      return
    }

    for (const {row, delta} of moves) {
      row.style.transition = "none"
      row.style.transform = `translateY(${delta}px)`
      row.style.zIndex = delta > 0 ? "3" : "2"
    }
    this.el.getBoundingClientRect()

    for (const {row} of moves) {
      const token = (this.tokens.get(row) || 0) + 1
      this.tokens.set(row, token)
      row.style.transition = towerMove
      row.style.transform = ""
      const finish = (event) => {
        if (event.propertyName !== "transform") return
        if (this.tokens.get(row) !== token) return
        row.removeEventListener("transitionend", finish)
        this.park(row)
      }
      row.addEventListener("transitionend", finish)
    }
  },
  rows() {
    return [...this.el.querySelectorAll(".tower-row")]
  },
  snapshot() {
    const places = new Map()
    for (const row of this.rows()) {
      const visual = row.getBoundingClientRect().top
      const offset = this.translateY(row)
      places.set(row.id, {visual, layout: visual - offset})
    }
    return places
  },
  layoutTop(row) {
    return row.getBoundingClientRect().top - this.translateY(row)
  },
  translateY(row) {
    const transform = getComputedStyle(row).transform
    if (!transform || transform === "none") return 0
    return new DOMMatrix(transform).m42
  },
  park(row) {
    row.style.transition = ""
    row.style.transform = ""
    row.style.zIndex = ""
  }
}

const AppFont = {
  mounted() { this.apply() },
  updated() { this.apply() },
  apply() {
    const font = this.el.dataset.font || "default"
    document.body.classList.remove("font-default", "font-audex", "font-motion-control")
    document.body.classList.add(`font-${font}`)
  }
}

const csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
const liveSocket = new LiveSocket("/live", Socket, {
  longPollFallbackMs: 2500,
  params: {_csrf_token: csrfToken},
  hooks: {...colocatedHooks, RaceAudio, AppFont, TimingTower},
})

// Show progress bar on live navigation and form submits
topbar.config({barColors: {0: "#29d"}, shadowColor: "rgba(0, 0, 0, .3)"})
window.addEventListener("phx:page-loading-start", _info => topbar.show(300))
window.addEventListener("phx:page-loading-stop", _info => topbar.hide())

// connect if there are any LiveViews on the page
themeAudio.boot()
liveSocket.connect()

// expose liveSocket on window for web console debug logs and latency simulation:
// >> liveSocket.enableDebug()
// >> liveSocket.enableLatencySim(1000)  // enabled for duration of browser session
// >> liveSocket.disableLatencySim()
window.liveSocket = liveSocket

// The lines below enable quality of life phoenix_live_reload
// development features:
//
//     1. stream server logs to the browser console
//     2. click on elements to jump to their definitions in your code editor
//
if (process.env.NODE_ENV === "development") {
  window.addEventListener("phx:live_reload:attached", ({detail: reloader}) => {
    // Enable server log streaming to client.
    // Disable with reloader.disableServerLogs()
    reloader.enableServerLogs()

    // Open configured PLUG_EDITOR at file:line of the clicked element's HEEx component
    //
    //   * click with "c" key pressed to open at caller location
    //   * click with "d" key pressed to open at function component definition location
    let keyDown
    window.addEventListener("keydown", e => keyDown = e.key)
    window.addEventListener("keyup", _e => keyDown = null)
    window.addEventListener("click", e => {
      if(keyDown === "c"){
        e.preventDefault()
        e.stopImmediatePropagation()
        reloader.openEditorAtCaller(e.target)
      } else if(keyDown === "d"){
        e.preventDefault()
        e.stopImmediatePropagation()
        reloader.openEditorAtDef(e.target)
      }
    }, true)

    window.liveReloader = reloader
  })
}

