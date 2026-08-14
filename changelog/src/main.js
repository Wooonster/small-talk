import "./styles.css"
import { changelogData } from "./content.js"

const app = document.querySelector("#app")
const languageKey = "smalltalk-changelog-language"

const state = {
  language: window.localStorage.getItem(languageKey) || "en"
}

const t = (value) => {
  if (typeof value === "string") return value
  return value?.[state.language] ?? value?.en ?? ""
}

const badgeLabel = (kind) => {
  const labels = changelogData.labels[state.language]

  switch (kind) {
    case "plan":
      return labels.plan
    case "archived":
      return labels.archived
    case "current":
      return labels.current
    case "commit":
      return labels.commit
    case "code":
      return labels.code
    default:
      return labels.derived
  }
}

const renderSources = (sources) =>
  sources
    .map(
      (source) => `
        <li class="source-pill">
          <span class="source-kind">${badgeLabel(source.kind)}</span>
          <span class="source-path">${source.path}</span>
        </li>
      `
    )
    .join("")

const renderGroup = (group) => {
  const labels = changelogData.labels[state.language]

  return `
    <section class="story-group">
      <div class="group-head">
        <h4>${t(group.title)}</h4>
        ${group.lane ? `<span class="lane-tag">${labels.lane} ${group.lane}</span>` : ""}
      </div>
      <ul class="group-list">
        ${group.items.map((item) => `<li>${t(item)}</li>`).join("")}
      </ul>
    </section>
  `
}

const renderHeuristic = (heuristic) => `
  <li class="heuristic-item">
    <p>${t(heuristic.text)}</p>
    <div class="heuristic-sources">${heuristic.sources
      .map((source) => `<span>${source}</span>`)
      .join("")}</div>
  </li>
`

const renderMilestone = (milestone, index) => {
  const labels = changelogData.labels[state.language]
  const metricLabel =
    state.language === "zh"
      ? `${milestone.metric.count}${t(milestone.metric.label)}`
      : `${milestone.metric.count} ${t(milestone.metric.label)}`

  return `
    <article class="milestone-card" id="${milestone.id}">
      <div class="milestone-rail">
        <span class="rail-dot"></span>
      </div>
      <div class="milestone-sheet">
        <div class="sheet-topline">
          <span class="sheet-badge">${t(milestone.badge)}</span>
          <span class="sheet-date">${milestone.date}</span>
        </div>
        <div class="sheet-header">
          <div>
            <p class="sheet-index">0${index + 1}</p>
            <h3>${t(milestone.title)}</h3>
          </div>
          <p class="story-count">${metricLabel}</p>
        </div>
        <p class="sheet-summary">${t(milestone.summary)}</p>

        <section class="surface-strip">
          <span class="section-label">${labels.surfaces}</span>
          <div class="chip-row">
            ${milestone.surfaces
              .map((surface) => `<span class="ticket-chip">${t(surface)}</span>`)
              .join("")}
          </div>
        </section>

        <section class="milestone-grid">
          <div class="milestone-column">
            <div class="section-head">
              <span class="section-kicker">${labels.stories}</span>
            </div>
            ${milestone.storyGroups.map(renderGroup).join("")}
          </div>
          <div class="milestone-column">
            <div class="section-head">
              <span class="section-kicker">${labels.heuristics}</span>
            </div>
            <ul class="heuristics-list">
              ${milestone.heuristics.map(renderHeuristic).join("")}
            </ul>
          </div>
        </section>

        <section class="provenance">
          <span class="section-label">${labels.provenance}</span>
          <ul class="source-list">${renderSources(milestone.sources)}</ul>
        </section>
      </div>
    </article>
  `
}

const renderDelta = () => {
  const labels = changelogData.labels[state.language]
  const comparison = changelogData.comparison
  const statusLabel = t(comparison.statusLabel) || labels.exactMatch
  const statusText = t(comparison.statusText) || labels.noDelta

  return `
    <section class="delta-panel" id="delta">
      <div class="delta-topline">
        <span class="sheet-badge">${labels.delta}</span>
        <span class="delta-status">${statusLabel}</span>
      </div>
      <h3>${t(comparison.title)}</h3>
      <p class="sheet-summary">${t(comparison.summary)}</p>
      <div class="delta-meta">
        <div>
          <span class="section-label">${labels.status}</span>
          <p>${statusText}</p>
        </div>
        <div>
          <span class="section-label">${labels.compared}</span>
          <p>${comparison.archivedRef}</p>
          <p>${comparison.currentRef}</p>
        </div>
      </div>
      <ul class="group-list">
        ${comparison.bullets.map((bullet) => `<li>${t(bullet)}</li>`).join("")}
      </ul>
    </section>
  `
}

const renderNav = () => {
  const labels = changelogData.labels[state.language]
  return `
    <nav class="top-nav">
      <a href="#summary">${labels.navSummary}</a>
      <a href="#delta">${labels.navDelta}</a>
      <a href="#timeline">${labels.navTimeline}</a>
      <button class="language-toggle" type="button" data-language-toggle>
        <span>EN</span>
        <span>中文</span>
      </button>
    </nav>
  `
}

function render() {
  const labels = changelogData.labels[state.language]
  const milestoneCount =
    state.language === "zh"
      ? `${changelogData.milestones.length}${labels.milestones}`
      : `${changelogData.milestones.length} ${labels.milestones}`

  app.innerHTML = `
    <div class="page-shell">
      ${renderNav()}

      <header class="hero" id="summary">
        <div class="hero-copy">
          <p class="eyebrow">${changelogData.project.name}</p>
          <h1>${t(changelogData.project.subtitle)}</h1>
          <p class="hero-deck">${t(changelogData.project.deck)}</p>
        </div>
        <aside class="hero-ticket">
          <div class="ticket-stamp">${labels.timeline}</div>
          <div class="ticket-line"></div>
          <p>${changelogData.milestones.length}</p>
          <span>${milestoneCount}</span>
        </aside>
      </header>

      <main class="timeline-layout" id="timeline">
        ${renderDelta()}

        <section class="timeline-head">
          <p class="eyebrow">${labels.timeline}</p>
          <h2>${t({
            en: "From plan, to rollback, to scale-up.",
            zh: "从计划、回撤，到规模化扩展。"
          })}</h2>
        </section>

        <section class="timeline-stack">
          ${changelogData.milestones.map(renderMilestone).join("")}
        </section>
      </main>
    </div>
  `

  app.querySelector("[data-language-toggle]")?.addEventListener("click", () => {
    state.language = state.language === "en" ? "zh" : "en"
    window.localStorage.setItem(languageKey, state.language)
    render()
  })
}

render()
