export function PageTitle({ eyebrow, title, body }: { eyebrow: string; title: string; body?: string }) {
  return <header className="page-title"><p className="eyebrow">{eyebrow}</p><h1>{title}</h1>{body && <p className="page-deck">{body}</p>}</header>;
}
