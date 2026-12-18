"""Refresh the README chart from GitHub with the authenticated gh CLI."""
import datetime as dt
from pathlib import Path
import subprocess


def main():
    dates = subprocess.check_output([
        "gh", "api", "--paginate", "-H", "Accept: application/vnd.github.star+json",
        "repos/sgammon/rules_graalvm/stargazers?per_page=100", "--jq", ".[].starred_at",
    ], text=True)
    stars = sorted(dt.date.fromisoformat(row[:10]) for row in dates.splitlines())
    start = dt.date(stars[0].year, 1, 1)
    today = dt.datetime.now(dt.timezone.utc).date()
    step = (len(stars) + 3) // 4

    def x(day):
        return round(50 + 618 * (day - start).days / max(1, (today - start).days), 1)

    def y(n):
        return round(188 - 144 * n / (4 * step), 1)

    svg = [
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 720 236" role="img" aria-labelledby="title">',
        f'<title id="title">Star dates of {len(stars)} current stargazers through {today}</title>',
        '<rect width="720" height="236" rx="12" fill="#101827"/>',
        '<g font-family="system-ui,sans-serif" font-size="13" fill="#d1ddeb">',
        f'<text x="50" y="26" font-weight="bold">GitHub stars</text><text x="668" y="26" text-anchor="end">{len(stars)} as of {today}</text>',
    ]
    for n in range(0, 4 * step + 1, step):
        svg.append(f'<path d="M50 {y(n)}H668" stroke="#334155"/><text x="39" y="{y(n)+4}" text-anchor="end">{n}</text>')
    for year in range(start.year, today.year + 1):
        svg.append(f'<text x="{x(dt.date(year, 1, 1))}" y="213" text-anchor="middle">{year}</text>')
    path = "".join(f"H{x(day)}V{y(n)}" for n, day in enumerate(stars, 1))
    svg.append(f'<path d="M50 188{path}H668" stroke="#4de3c1" stroke-width="3" fill="none"/></g></svg>')
    (Path(__file__).resolve().parents[2] / "docs/images/star-history.svg").write_text("\n".join(svg) + "\n")


if __name__ == "__main__":
    main()
