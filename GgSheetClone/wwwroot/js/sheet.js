$(function () {
    // Create sheet
    $('#btnCreateSheet').on('click', function () {
        const name = $('#sheetName').val();
        if (!name) {
            alert('Sheet name is required');
            return;
        }
        $.ajax({
            url: '/api/sheet/create',
            method: 'POST',
            contentType: 'application/json',
            data: JSON.stringify({ name }),
            success: function (res) {
                alert('Created! SheetId: ' + res.sheetId);
                // Optionally: load columns/rows here
            },
            error: function (xhr) {
                alert(xhr.responseText);
            }
        });
    });

    // TODO: Add AJAX to load columns/rows and render grid
});
