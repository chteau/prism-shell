LauncherPane {
    hint: "Open a project"
    everything: false; sorted: false
    items: Feed.info.projects.map(p => ({ name: p.name, glyph: "\uf07b", open: () => Feed.openProject(p) }))
}
