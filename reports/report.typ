// House style for reports and design docs.
// Usage, with this file copied next to the document:
//   #import "report.typ": *
//   #show: report.with(title: [...], author: "Adithya Nair", date: datetime.today())

#let ink = rgb("#1a1a1a")
#let muted = rgb("#555555")
#let linkblue = rgb("#2563a8")
#let codebg = rgb("#f4f4f4")

#let report(title: none, author: "Adithya Nair", date: datetime.today(), body) = {
  set document(title: title, author: author)
  set text(lang: "en", font: "IBM Plex Serif", size: 11pt, fill: ink)
  set page(
    paper: "a4",
    margin: 2.5cm,
    numbering: "1",
    footer: context align(center, text(size: 9pt, fill: muted, counter(page).display("1"))),
  )
  set par(justify: true, leading: 0.75em, spacing: 1.2em)

  set heading(numbering: "1.1")
  show heading: set text(font: "IBM Plex Serif")
  show heading.where(level: 1): it => block(above: 2em, below: 1em, text(size: 1.4em, weight: 700, fill: rgb("#111111"), it))
  show heading.where(level: 2): it => block(above: 1.5em, below: 0.75em, text(size: 1.15em, weight: 600, fill: rgb("#222222"), it))
  show heading.where(level: 3): it => block(above: 1.2em, below: 0.5em, text(size: 1em, weight: 600, fill: rgb("#444444"), it))

  show link: it => text(fill: linkblue, font: "IBM Plex Sans", underline(it))
  show raw: set text(font: "IBM Plex Mono", size: 0.9em)
  show raw.where(block: true): it => block(fill: codebg, inset: 1em, radius: 4pt, width: 100%, it)
  show quote.where(block: true): it => pad(left: 1.5em, block(
    stroke: (left: 3pt + rgb("#cccccc")),
    inset: (left: 1em),
    text(style: "italic", fill: muted, it.body),
  ))

  set figure(gap: 0.8em)
  show figure.caption: set text(size: 0.9em)
  show figure.where(kind: table): set figure.caption(position: top)

  show math.equation: set text(font: "IBM Plex Math")
  set math.equation(numbering: "(1)")
  set list(indent: 0.5em)
  set enum(indent: 0.5em)

  if title != none {
    block(below: 2em, stack(
      spacing: 0.8em,
      text(size: 1.8em, weight: 700, fill: rgb("#111111"), title),
      text(fill: muted, {
        author
        if date != none { [ #sym.dot.c ] + date.display("[day] [month repr:long] [year]") }
      }),
    ))
  }

  body
}

// Booktabs-style table: top, header and bottom rules only.
// Pass `columns`, `align` and the body cells as you would to `table`;
// pass the header cells as an array to `header`.
#let booktab(header: (), ..args) = table(
  stroke: none,
  inset: (x: 0.6em, y: 0.45em),
  table.hline(stroke: 0.8pt),
  table.header(..header.map(h => strong(h))),
  table.hline(stroke: 0.5pt),
  ..args,
  table.hline(stroke: 0.8pt),
)
