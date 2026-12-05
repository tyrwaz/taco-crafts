/* ==========================================================================
   Kinato's Apothecary — Interactive FX Engine & TacoCrafts Data App
   ========================================================================== */

const VENDOR_VIALS = new Set(["Empty Vial", "Leaded Vial"]);
const VENDOR_VIAL_IDS = new Set([3371, 3372]);

const ICON_MAP = {
  1249630: "inv_inscription_inkcerulean01",
  3230: "inv_potion_91",
  1245250: "inv_potion_77",
  2329: "inv_potion_56",
  3171: "inv_potion_06",
  1251736: "inv_misc_potionsetf",
  1250789: "inv_potion_126",
  1251730: "inv_misc_potionsetc",
  3176: "inv_potion_79",
  1250779: "trade_alchemy_dpotion_a17",
  3172: "inv_potion_08",
  7841: "inv_potion_13",
  7836: "inv_drink_12",
  7179: "inv_potion_17",
  8240: "inv_potion_10",
  3177: "inv_potion_64",
  7183: "inv_potion_63",
  2334: "inv_potion_42",
  1250793: "inv_potion_113",
  1250795: "inv_potion_115",
  7837: "inv_potion_38",
  3173: "inv_potion_71",
  1251742: "inv_misc_potionsete",
  1249631: "inv_inscription_inkpurple02",
  1230564: "spell_arcane_manatap",
  1245246: "inv_potion_106",
  2331: "inv_potion_70",
  2332: "inv_potion_02",
  1251729: "trade_alchemy_dpotion_d14",
  3170: "inv_potion_78",
  6617: "inv_potion_24",
  1249633: "trade_alchemy",
  7255: "inv_potion_09",
  3452: "inv_potion_72",
  3448: "inv_potion_18",
  6624: "inv_potion_04",
  3450: "inv_potion_43",
  7845: "inv_potion_55"
};

// Realistic fallback matching Kinato's live TacoCrafts schema: 1 payload
// Used automatically if ./data.json isn't adjacent during local preview.
const FALLBACK_DATA = {
  schema: 1,
  character: "Kinato",
  realm: "",
  faction: "Horde",
  classKey: "DRUID",
  updated: 1795449976,
  materials: [
    { name: "Dreamfoil", count: 14, icon: "inv_herb_dreamfoil" },
    { name: "Golden Sansam", count: 12, icon: "inv_herb_sansamroot" },
    { name: "Mountain Silversage", count: 9, icon: "inv_herb_mountainsilversage" },
    { name: "Sungrass", count: 8, icon: "inv_herb_18" },
    { name: "Crystal Vial", count: 18, icon: "inv_alchemy_crystalvial" },
    { name: "Plaguebloom", count: 6, icon: "inv_herb_plaguebloom" },
    { name: "Stonescale Oil", count: 3, icon: "inv_potion_68" },
    { name: "Fire Oil", count: 4, icon: "inv_potion_38" },
    { name: "Icecap", count: 5, icon: "inv_herb_icecap" },
    { name: "Khadgar's Whisker", count: 7, icon: "inv_herb_08" },
    { name: "Blindweed", count: 0 },
    { name: "Goldthorn", count: 0 }
  ],
  professions: [
    {
      name: "Alchemy",
      skillId: 3,
      level: 278,
      maxLevel: 300,
      recipes: [
        {
          name: "Major Healing Potion",
          icon: "inv_potion_54",
          reagents: [
            { name: "Golden Sansam", count: 2 },
            { name: "Mountain Silversage", count: 1 },
            { name: "Crystal Vial", count: 1 }
          ]
        },
        {
          name: "Elixir of Superior Defense",
          icon: "inv_potion_66",
          reagents: [
            { name: "Stonescale Oil", count: 2 },
            { name: "Sungrass", count: 1 },
            { name: "Crystal Vial", count: 1 }
          ]
        },
        {
          name: "Elixir of the Mongoose",
          icon: "inv_potion_32",
          reagents: [
            { name: "Mountain Silversage", count: 2 },
            { name: "Plaguebloom", count: 2 },
            { name: "Crystal Vial", count: 1 }
          ]
        },
        {
          name: "Arcane Elixir",
          icon: "inv_potion_30",
          reagents: [
            { name: "Blindweed", count: 1 },
            { name: "Goldthorn", count: 1 },
            { name: "Crystal Vial", count: 1 }
          ]
        },
        {
          name: "Greater Arcane Elixir",
          icon: "inv_potion_25",
          reagents: [
            { name: "Dreamfoil", count: 3 },
            { name: "Mountain Silversage", count: 1 },
            { name: "Crystal Vial", count: 1 }
          ]
        },
        {
          name: "Arcanite Bar",
          icon: "inv_misc_stonetablet_05",
          reagents: [
            { name: "Thorium Bar", count: 1 },
            { name: "Arcane Crystal", count: 1 }
          ]
        },
        {
          name: "Blackmouth Oil",
          icon: "inv_drink_12",
          reagents: [{ name: "Oily Blackmouth", count: 2 }]
        },
        {
          name: "Catseye Draught",
          icon: "inv_potion_36",
          reagents: [
            { name: "Goldthorn", count: 1 },
            { name: "Fadeleaf", count: 1 }
          ]
        },
        {
          name: "Free Action Potion",
          icon: "inv_potion_04",
          reagents: [
            { name: "Blackmouth Oil", count: 2 },
            { name: "Stranglekelp", count: 1 }
          ]
        },
        {
          name: "Greater Fire Protection Potion",
          icon: "inv_potion_24",
          reagents: [
            { name: "Elemental Fire", count: 1 },
            { name: "Dreamfoil", count: 1 },
            { name: "Crystal Vial", count: 1 }
          ]
        },
        {
          name: "Limited Invulnerability Potion",
          icon: "inv_potion_62",
          reagents: [
            { name: "Blindweed", count: 2 },
            { name: "Ghost Mushroom", count: 1 },
            { name: "Crystal Vial", count: 1 }
          ]
        },
        {
          name: "Greater Stoneshield Potion",
          icon: "inv_potion_69",
          reagents: [
            { name: "Stonescale Oil", count: 3 },
            { name: "Thorium Ore", count: 1 },
            { name: "Crystal Vial", count: 1 }
          ]
        },
        {
          name: "Mighty Rage Potion",
          icon: "inv_potion_41",
          reagents: [
            { name: "Gromsblood", count: 3 },
            { name: "Crystal Vial", count: 1 }
          ]
        },
        {
          name: "Shadow Oil",
          icon: "inv_potion_23",
          reagents: [
            { name: "Fadeleaf", count: 4 },
            { name: "Grave Moss", count: 4 }
          ]
        },
        {
          name: "Fire Oil",
          icon: "inv_potion_38",
          reagents: [{ name: "Firefin Snapper", count: 2 }]
        },
        {
          name: "Stonescale Oil",
          icon: "inv_potion_68",
          reagents: [{ name: "Stonescale Eel", count: 1 }]
        },
        {
          name: "Elixir of Greater Intellect",
          icon: "inv_potion_10",
          reagents: [
            { name: "Blindweed", count: 1 },
            { name: "Khadgar's Whisker", count: 1 },
            { name: "Crystal Vial", count: 1 }
          ]
        },
        {
          name: "Elixir of Shadow Power",
          icon: "inv_potion_46",
          reagents: [
            { name: "Ghost Mushroom", count: 3 },
            { name: "Crystal Vial", count: 1 }
          ]
        },
        {
          name: "Restorative Potion",
          icon: "inv_potion_01",
          reagents: [
            { name: "Elemental Earth", count: 1 },
            { name: "Goldthorn", count: 1 },
            { name: "Crystal Vial", count: 1 }
          ]
        },
        {
          name: "Swiftness Potion",
          icon: "inv_potion_95",
          reagents: [
            { name: "Swiftthistle", count: 1 },
            { name: "Briarthorn", count: 1 }
          ]
        },
        {
          name: "Philosopher's Stone",
          icon: "inv_misc_orb_01",
          reagents: [
            { name: "Iron Bar", count: 4 },
            { name: "Black Vitriol", count: 1 },
            { name: "Purple Lotus", count: 4 },
            { name: "Firebloom", count: 4 }
          ]
        },
        {
          name: "Transmute: Undeath to Water",
          icon: "spell_nature_acid_01",
          reagents: [{ name: "Essence of Undeath", count: 1 }]
        },
        {
          name: "Elixir of Demonslaying",
          icon: "inv_potion_27",
          reagents: [
            { name: "Gromsblood", count: 1 },
            { name: "Ghost Mushroom", count: 1 },
            { name: "Crystal Vial", count: 1 }
          ]
        },
        {
          name: "Wildvine Potion",
          icon: "inv_potion_34",
          reagents: [
            { name: "Wildvine", count: 1 },
            { name: "Purple Lotus", count: 1 },
            { name: "Crystal Vial", count: 1 }
          ]
        }
      ]
    }
  ]
};

// State
const state = {
  character: "Kinato",
  theme: localStorage.getItem("kinato-theme") || "silver",
  filter: "all",
  search: "",
  sort: "alpha",
  recipes: [],
  activeRecipe: null,
  batchQty: 1
};

// ==========================================================================
// 1. Live HTML5 Canvas Ambient FX Engine
// ==========================================================================
const fxCanvas = document.getElementById("fx-canvas");
const fxCtx = fxCanvas.getContext("2d");
let fxW = window.innerWidth;
let fxH = window.innerHeight;
const dpr = Math.min(window.devicePixelRatio || 1, 2);

const motes = [];
const bursts = [];
const trail = [];

function resizeFx() {
  fxW = window.innerWidth;
  fxH = window.innerHeight;
  fxCanvas.width = Math.floor(fxW * dpr);
  fxCanvas.height = Math.floor(fxH * dpr);
  fxCtx.setTransform(dpr, 0, 0, dpr, 0, 0);
}
resizeFx();
window.addEventListener("resize", resizeFx);

function getThemeHues() {
  return state.theme === "goth"
    ? { primary: 332, secondary: 285, spark: 345 }
    : { primary: 262, secondary: 198, spark: 248 };
}

for (let i = 0; i < 42; i++) {
  motes.push({
    x: Math.random() * fxW,
    y: Math.random() * fxH,
    r: 1.2 + Math.random() * 2.6,
    vy: -0.15 - Math.random() * 0.35,
    vx: (Math.random() - 0.5) * 0.22,
    phase: Math.random() * Math.PI * 2,
    alt: Math.random() > 0.65
  });
}

function spawnBrewBurst(x, y, count = 24) {
  const hues = getThemeHues();
  for (let i = 0; i < count; i++) {
    const angle = (Math.PI * 2 * i) / count + Math.random() * 0.3;
    const speed = 1.4 + Math.random() * 3.8;
    bursts.push({
      x,
      y,
      vx: Math.cos(angle) * speed,
      vy: Math.sin(angle) * speed - 0.8,
      life: 1,
      size: 1.6 + Math.random() * 2.8,
      hue: i % 3 === 0 ? hues.secondary : hues.primary
    });
  }
}

let lastTrailTime = 0;
window.addEventListener("pointermove", (e) => {
  const now = performance.now();
  if (now - lastTrailTime < 32) return;
  lastTrailTime = now;
  const hues = getThemeHues();
  trail.push({
    x: e.clientX,
    y: e.clientY,
    vx: (Math.random() - 0.5) * 0.6,
    vy: -0.35 - Math.random() * 0.5,
    life: 0.75,
    size: 1.4 + Math.random() * 1.8,
    hue: Math.random() > 0.4 ? hues.primary : hues.secondary
  });
});

let fxTime = 0;
function tickFx() {
  fxTime += 0.016;
  fxCtx.clearRect(0, 0, fxW, fxH);
  const hues = getThemeHues();

  // Floating ambient potion motes
  for (const m of motes) {
    m.x += m.vx + Math.sin(fxTime * 0.9 + m.phase) * 0.16;
    m.y += m.vy;
    if (m.y < -12) { m.y = fxH + 12; m.x = Math.random() * fxW; }
    if (m.x < -12) m.x = fxW + 12;
    if (m.x > fxW + 12) m.x = -12;

    const alpha = 0.18 + 0.34 * (0.5 + 0.5 * Math.sin(fxTime * 2.1 + m.phase));
    const hue = m.alt ? hues.secondary : hues.primary;
    fxCtx.fillStyle = `hsla(${hue}, 88%, 74%, ${alpha})`;
    fxCtx.beginPath();
    fxCtx.arc(m.x, m.y, m.r, 0, Math.PI * 2);
    fxCtx.fill();
  }

  // Cursor stardust trail
  for (let i = trail.length - 1; i >= 0; i--) {
    const p = trail[i];
    p.x += p.vx;
    p.y += p.vy;
    p.life -= 0.025;
    if (p.life <= 0) { trail.splice(i, 1); continue; }
    fxCtx.fillStyle = `hsla(${p.hue}, 95%, 78%, ${p.life * 0.55})`;
    fxCtx.beginPath();
    fxCtx.arc(p.x, p.y, p.size * p.life, 0, Math.PI * 2);
    fxCtx.fill();
  }

  // Celebratory brew bursts
  for (let i = bursts.length - 1; i >= 0; i--) {
    const b = bursts[i];
    b.x += b.vx;
    b.y += b.vy;
    b.vy += 0.07;
    b.life -= 0.026;
    if (b.life <= 0) { bursts.splice(i, 1); continue; }
    fxCtx.fillStyle = `hsla(${b.hue}, 95%, 74%, ${b.life})`;
    fxCtx.beginPath();
    fxCtx.arc(b.x, b.y, b.size * b.life, 0, Math.PI * 2);
    fxCtx.fill();
  }

  requestAnimationFrame(tickFx);
}
tickFx();

// ==========================================================================
// 2. Theme Switching
// ==========================================================================
function applyTheme(nextTheme, burstOrigin) {
  state.theme = nextTheme;
  document.documentElement.setAttribute("data-theme", nextTheme);
  localStorage.setItem("kinato-theme", nextTheme);

  document.querySelectorAll(".theme-pill").forEach((btn) => {
    const active = btn.dataset.themeTarget === nextTheme;
    btn.classList.toggle("active", active);
    btn.setAttribute("aria-pressed", String(active));
  });

  if (burstOrigin) {
    spawnBrewBurst(burstOrigin.x, burstOrigin.y, 26);
  }
}

document.querySelectorAll(".theme-pill").forEach((btn) => {
  btn.addEventListener("click", (e) => {
    const rect = btn.getBoundingClientRect();
    applyTheme(btn.dataset.themeTarget, {
      x: rect.left + rect.width / 2,
      y: rect.top + rect.height / 2
    });
  });
});

applyTheme(state.theme);

// ==========================================================================
// 3. Data Loading & Recipe Normalization (TacoCrafts schema: 1)
// ==========================================================================
function classifyRecipe(name) {
  const n = name.toLowerCase();
  if (n.includes("potion") || n.includes("draught")) return "potion";
  if (n.includes("elixir") || n.includes("flask")) return "elixir";
  if (n.includes("oil")) return "oil";
  return "other";
}

function getCatColor(cat) {
  return {
    potion: "var(--cat-potion)",
    elixir: "var(--cat-elixir)",
    oil: "var(--cat-oil)",
    other: "var(--cat-other)"
  }[cat] || "var(--accent)";
}

function iconUrl(icon) {
  if (!icon) return null;
  if (icon.startsWith("http")) return icon;
  return `https://wow.zamimg.com/images/wow/icons/large/${icon.toLowerCase()}.jpg`;
}

function fallbackFlaskSvg(cat) {
  const color = getCatColor(cat);
  return `
    <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="${color}" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
      <path d="M10 2h4"/>
      <path d="M10 2v6l-5 9a3 3 0 0 0 2.6 4.5h8.8A3 3 0 0 0 19 17l-5-9V2"/>
      <path d="M7.5 15.5h9" opacity="0.65"/>
    </svg>
  `;
}

function formatSyncTime(epochSec) {
  if (!epochSec) return "Synced via TacoCrafts";
  const d = new Date(epochSec * 1000);
  return "Last synced " + d.toLocaleString("en-US", {
    month: "short",
    day: "numeric",
    hour: "numeric",
    minute: "2-digit"
  });
}

function hydrateData(raw, isLive) {
  // Support both TacoCrafts schema v2 (characters array) and schema v1
  let charObj = raw;
  if (Array.isArray(raw.characters) && raw.characters.length) {
    charObj =
      raw.characters.find((c) => c.character === raw.primaryCharacter) ||
      raw.characters[0];
  }

  state.character = charObj.character || "Kinato";
  const faction = charObj.faction || "Horde";
  const classKey = charObj.classKey
    ? charObj.classKey.charAt(0).toUpperCase() + charObj.classKey.slice(1).toLowerCase()
    : "Druid";
  const realm = charObj.realm ? ` · ${charObj.realm}` : "";

  document.getElementById("char-meta").textContent = `${faction} · ${classKey}${realm}`;
  document.getElementById("sync-text").textContent = formatSyncTime(charObj.updated || raw.updated);
  if (isLive) {
    document.getElementById("data-mode-pill").hidden = false;
  }

  // Alchemy profession
  const alch =
    (charObj.professions || []).find((p) => /alchemy/i.test(p.name)) ||
    charObj.professions?.[0];
  const level = alch?.level ?? 300;
  const maxLevel = alch?.maxLevel ?? 300;
  const pct = Math.min(100, Math.round((level / maxLevel) * 1000) / 10);

  document.getElementById("skill-cur").textContent = level;
  document.getElementById("skill-max").textContent = maxLevel;
  document.getElementById("vial-fill").style.width = `${pct}%`;

  // Normalize recipes (ingredients only — no bag inventory tracking)
  state.recipes = (alch?.recipes || []).map((r) => {
    const cat = classifyRecipe(r.name);
    const reagents = (r.reagents || [])
      .filter((rg) => !VENDOR_VIALS.has(rg.name) && !VENDOR_VIAL_IDS.has(rg.itemId))
      .map((rg) => ({
        name: rg.name,
        need: Number(rg.count || 1)
      }));

    return {
      name: r.name,
      cat,
      icon: r.icon || (r.spellId ? ICON_MAP[r.spellId] : null) || null,
      reagents
    };
  });

  renderStats();
  renderGrid();
}

async function init() {
  try {
    const res = await fetch("./data.json", { cache: "no-store" });
    if (!res.ok) throw new Error("No local data.json");
    const json = await res.json();
    hydrateData(json, true);
  } catch {
    hydrateData(FALLBACK_DATA, false);
  }
}

// ==========================================================================
// 4. Rendering: Stats, Recipe Grid (with 3D Tilt), Bags & Modal
// ==========================================================================
function renderStats() {
  const total = state.recipes.length;
  const counts = { all: total, potion: 0, elixir: 0, oil: 0, other: 0 };
  for (const r of state.recipes) {
    counts[r.cat]++;
  }

  document.getElementById("stat-total").textContent = total;
  document.getElementById("stat-breakdown").textContent = `${counts.potion} · ${counts.elixir} · ${counts.oil}`;
  document.getElementById("stat-breakdown-sub").textContent = `Potions · Elixirs · Oils (+${counts.other} other)`;

  Object.entries(counts).forEach(([k, v]) => {
    const el = document.getElementById(`count-${k}`);
    if (el) el.textContent = v;
  });
}

function getFilteredRecipes() {
  const q = state.search.trim().toLowerCase();
  let list = state.recipes.filter((r) => {
    if (state.filter !== "all" && r.cat !== state.filter) return false;
    if (q) {
      const inName = r.name.toLowerCase().includes(q);
      const inMats = r.reagents.some((rg) => rg.name.toLowerCase().includes(q));
      if (!inName && !inMats) return false;
    }
    return true;
  });

  if (state.sort === "za") {
    list.sort((a, b) => b.name.localeCompare(a.name));
  } else if (state.sort === "fewest") {
    list.sort((a, b) => a.reagents.length - b.reagents.length || a.name.localeCompare(b.name));
  } else if (state.sort === "category") {
    const order = { potion: 0, elixir: 1, oil: 2, other: 3 };
    list.sort((a, b) => order[a.cat] - order[b.cat] || a.name.localeCompare(b.name));
  } else {
    list.sort((a, b) => a.name.localeCompare(b.name));
  }
  return list;
}

function attachTiltEffect(card) {
  card.addEventListener("pointermove", (e) => {
    const rect = card.getBoundingClientRect();
    const px = (e.clientX - rect.left) / rect.width;
    const py = (e.clientY - rect.top) / rect.height;
    card.style.setProperty("--mx", `${(px * 100).toFixed(1)}%`);
    card.style.setProperty("--my", `${(py * 100).toFixed(1)}%`);
    const rx = (0.5 - py) * 7;
    const ry = (px - 0.5) * 7;
    card.style.transform = `perspective(700px) rotateX(${rx.toFixed(2)}deg) rotateY(${ry.toFixed(2)}deg) translateY(-3px)`;
  });
  card.addEventListener("pointerleave", () => {
    card.style.transform = "";
  });
}

function renderGrid() {
  const grid = document.getElementById("recipe-grid");
  const empty = document.getElementById("empty-state");
  const list = getFilteredRecipes();

  document.getElementById("result-counter").textContent = `Showing ${list.length} of ${state.recipes.length}`;
  grid.innerHTML = "";

  if (!list.length) {
    empty.hidden = false;
    return;
  }
  empty.hidden = true;

  const frag = document.createDocumentFragment();
  for (const r of list) {
    const card = document.createElement("article");
    card.className = "recipe-card";
    card.setAttribute("tabindex", "0");

    const imgSrc = iconUrl(r.icon);
    const iconHtml = imgSrc
      ? `<img src="${imgSrc}" alt="" loading="lazy" onerror="this.parentElement.innerHTML='${fallbackFlaskSvg(r.cat).replace(/'/g, "&#39;").replace(/\n/g, "")}'" />`
      : fallbackFlaskSvg(r.cat);

    const reagentsHtml = r.reagents.map((rg) => `
      <div class="reagent-row">
        <span class="reagent-name">${rg.name}</span>
        <span class="reagent-qty">×${rg.need}</span>
      </div>
    `).join("");

    card.innerHTML = `
      <div class="card-top">
        <div class="icon-frame">${iconHtml}</div>
        <div class="card-title-group">
          <h3 class="card-name">${r.name}</h3>
          <div class="card-meta-row">
            <span class="cat-pill" style="--cat-color: ${getCatColor(r.cat)}">${r.cat}</span>
          </div>
        </div>
      </div>
      <div class="reagents-list">${reagentsHtml}</div>
      <div class="card-foot">
        <span>${r.reagents.length} reagent${r.reagents.length === 1 ? "" : "s"}</span>
        <span class="card-cta">Order / Whisper →</span>
      </div>
    `;

    attachTiltEffect(card);
    card.addEventListener("click", (e) => {
      spawnBrewBurst(e.clientX, e.clientY, 16);
      openModal(r);
    });
    card.addEventListener("keydown", (e) => {
      if (e.key === "Enter" || e.key === " ") {
        e.preventDefault();
        openModal(r);
      }
    });

    frag.appendChild(card);
  }
  grid.appendChild(frag);
}

// ==========================================================================
// 5. Recipe Order & Whisper Modal
// ==========================================================================
const modal = document.getElementById("recipe-modal");

function updateModalContent() {
  const r = state.activeRecipe;
  if (!r) return;
  const qty = state.batchQty;

  document.getElementById("modal-cat").textContent = r.cat.toUpperCase();
  document.getElementById("modal-title").textContent = r.name;
  document.getElementById("modal-status").textContent =
    `Bring the reagents below for ${qty}× — Empty & Leaded vials are on the house.`;

  const imgSrc = iconUrl(r.icon);
  const iconWrap = document.getElementById("modal-icon-wrap");
  iconWrap.innerHTML = imgSrc
    ? `<img src="${imgSrc}" alt="" onerror="this.parentElement.innerHTML='${fallbackFlaskSvg(r.cat).replace(/'/g, "&#39;").replace(/\n/g, "")}'" />`
    : fallbackFlaskSvg(r.cat);

  const reagentsEl = document.getElementById("modal-reagents");
  const bringParts = [];
  reagentsEl.innerHTML = r.reagents.map((rg) => {
    const totalNeed = rg.need * qty;
    bringParts.push(`${totalNeed}x ${rg.name}`);
    return `
      <div class="reagent-row">
        <span class="reagent-name">${rg.name}</span>
        <span class="reagent-qty">×${totalNeed}</span>
      </div>
    `;
  }).join("");

  const whisper = `/w ${state.character} Hey! Could you craft ${qty}x [${r.name}]? I'll bring ${bringParts.join(", ")}!`;
  document.getElementById("whisper-preview").textContent = whisper;
}

function openModal(recipe) {
  state.activeRecipe = recipe;
  state.batchQty = 1;
  document.querySelectorAll(".batch-pill").forEach((b) => {
    b.classList.toggle("active", b.dataset.qty === "1");
  });
  updateModalContent();
  modal.hidden = false;
}

function closeModal() {
  modal.hidden = true;
  document.getElementById("modal-icon-wrap").innerHTML = "";
}

document.getElementById("modal-close").addEventListener("click", closeModal);
modal.addEventListener("click", (e) => {
  if (e.target === modal) closeModal();
});
window.addEventListener("keydown", (e) => {
  if (e.key === "Escape" && !modal.hidden) closeModal();
});

document.querySelectorAll(".batch-pill").forEach((pill) => {
  pill.addEventListener("click", () => {
    state.batchQty = Number(pill.dataset.qty);
    document.querySelectorAll(".batch-pill").forEach((b) => b.classList.toggle("active", b === pill));
    updateModalContent();
  });
});

let toastTimer;
function showToast(msg) {
  const toast = document.getElementById("toast");
  toast.textContent = msg;
  toast.classList.add("show");
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => toast.classList.remove("show"), 2400);
}

document.getElementById("copy-whisper-btn").addEventListener("click", async (e) => {
  const text = document.getElementById("whisper-preview").textContent;
  try {
    await navigator.clipboard.writeText(text);
    showToast("✦ Whisper copied — paste straight into WoW!");
  } catch {
    showToast("Whisper ready to copy above!");
  }
  const rect = e.currentTarget.getBoundingClientRect();
  spawnBrewBurst(rect.left + rect.width / 2, rect.top + rect.height / 2, 32);
});

// ==========================================================================
// 6. Filter, Search, Sort & Quick-Filter Listeners
// ==========================================================================
function setFilter(next) {
  state.filter = next;
  document.querySelectorAll("#filter-chips .chip").forEach((c) => {
    const active = c.dataset.filter === next;
    c.classList.toggle("active", active);
    c.setAttribute("aria-pressed", String(active));
  });
  renderGrid();
}

document.querySelectorAll("#filter-chips .chip").forEach((chip) => {
  chip.addEventListener("click", () => setFilter(chip.dataset.filter));
});

document.getElementById("search-input").addEventListener("input", (e) => {
  state.search = e.target.value;
  renderGrid();
});

document.getElementById("sort-select").addEventListener("change", (e) => {
  state.sort = e.target.value;
  renderGrid();
});

document.getElementById("reset-filters-btn").addEventListener("click", () => {
  state.search = "";
  document.getElementById("search-input").value = "";
  setFilter("all");
});

init();
