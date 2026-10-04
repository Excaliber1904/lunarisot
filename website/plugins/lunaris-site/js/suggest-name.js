// LunarisOT: "Suggest a Name" beside the Character Name field (the sign-up and Create Character). Each click asks
// /suggest-name (plugins/lunaris-site/lib/NameIdeas.php) for a name that passes every check of the form, for the Sex
// picked if any, and puts it in the field with the form's green "Good" line. Without JavaScript the link stays hidden.
(function () {
	'use strict';
	var button = document.getElementById('suggest_name');
	var field = document.getElementById('character_name');
	if (!button || !field || !window.fetch || !window.JSON) {
		return;
	}
	var message = document.getElementById('character_error');
	var mark = document.getElementById('character_indicator');

	function say(good, text, name) {
		if (!message) {
			return;
		}
		var line = document.createElement('span');
		line.style.color = good ? 'green' : 'red';
		line.appendChild(document.createTextNode(text));
		if (name) {
			line.appendChild(document.createElement('br'));
			var bold = document.createElement('b');
			bold.appendChild(document.createTextNode(name));
			line.appendChild(bold);
		}
		message.textContent = '';
		message.appendChild(line);
		if (mark) {
			mark.src = 'images/global/general/' + (good ? 'ok' : 'nok') + '.gif';
			mark.style.display = '';
		}
	}

	button.hidden = false;
	button.addEventListener('click', function (event) {
		event.preventDefault();
		if (button.disabled) {
			return;
		}
		button.disabled = true;
		var sex = document.querySelector('input[name="sex"]:checked');
		var url = button.getAttribute('data-url') + (sex ? '?sex=' + encodeURIComponent(sex.value) : '');
		fetch(url, { credentials: 'same-origin', headers: { Accept: 'application/json' } })
			.then(function (answer) {
				return answer.json();
			})
			.then(function (data) {
				if (data && typeof data.name === 'string' && /^[A-Za-z ]+$/.test(data.name)) {
					field.value = data.name;
					say(true, 'Good. Your name will be:', data.name);
				} else {
					say(false, data && typeof data.error === 'string' ? data.error : 'No name idea right now. Please try again, or type your own.');
				}
			})
			.catch(function () {
				say(false, 'No name idea right now. Please try again, or type your own.');
			})
			.then(function () {
				button.disabled = false;
			});
	});
})();
