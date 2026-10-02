// News ticker (news.tickers.html.twig): a click on an entry shows its full text, a second click the short text again.
// The open/closed look (+/-) is in lunaris.css (.lx-ticker__row.is-open).
function TickerAction(id) {
	var row = document.getElementById(id);
	if (!row) {
		return;
	}
	var open = !row.classList.contains('is-open');
	row.classList.toggle('is-open', open);
	var shortText = document.getElementById(id + '-ShortText');
	var fullText = document.getElementById(id + '-FullText');
	if (shortText) {
		shortText.style.display = open ? 'none' : 'block';
	}
	if (fullText) {
		fullText.style.display = open ? 'block' : 'none';
	}
}
