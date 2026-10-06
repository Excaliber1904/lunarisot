// TibiaOT (Astra review 03, round 2, A-09): with a token (Admin > Server Data) a POST that sends it in the X-CSRF-Token
// header; without one (the installer) a GET as before
function performInstall(url, token) {
	var lastResponseLength = false;
	var lastId = 1;

	var ajaxRequest = $.ajax({
		type: token ? 'post' : 'get',
		url: url,
		headers: token ? {'X-CSRF-Token': token} : {},
		data: token ? '' : {},
		dataType: 'html',
		processData: false,
		xhrFields: {
			// Getting on progress streaming response
			onprogress: function (e) {
				var progressResponse;
				var response = e.currentTarget.response;
				progressResponse = response;
				if (lastResponseLength === false) {
					progressResponse = response;
					lastResponseLength = response.length;
				}
				else {
					progressResponse = response.substring(lastResponseLength);
					lastResponseLength = response.length;
				}

				$('<div id="success-' + (lastId + 1) + '">' + progressResponse + '</div>').insertAfter("#success-" + lastId);
				lastId = lastId + 1;
			}
		}
	});
	// On completed
	ajaxRequest.done(function(/*data*/) {
		$('#spinner').hide();
		$('#reload_button').show();
	});
	// On failed
	ajaxRequest.fail(function(error){
		console.log('Error: ', error);
		$('<span class="error">Error while doing AJAX request. Please refresh the page.</span>').insertAfter("#success-" + lastId);
	});
}
