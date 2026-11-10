// Random wallpaper per new tab, like Brave's "random custom images".
const name = WALLPAPERS[Math.floor(Math.random() * WALLPAPERS.length)];
const bg = document.getElementById("bg");
const img = new Image();
img.onload = () => {
  bg.style.backgroundImage = `url("wallpapers/${encodeURIComponent(name)}")`;
  bg.classList.add("ready");
};
img.src = `wallpapers/${encodeURIComponent(name)}`;

const clock = document.getElementById("clock");
const tick = () => {
  clock.textContent = new Date().toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
};
tick();
setInterval(tick, 1000);
