(function(){
    // Simple client-side spreadsheet renderer: 100 rows x 26 cols (A-Z)
    const ROWS = 100;
    const COLS = 26;
    const gridEl = document.getElementById('grid');
    const rowHeadersEl = document.getElementById('rowHeaders');
    const colHeadersEl = document.getElementById('colHeaders');
    const formulaBar = document.getElementById('formulaBar');

    // Data model
    const data = Array.from({length: ROWS}, ()=>Array.from({length: COLS}, ()=>''));

    // Utilities
    function colName(n){
        let s='';
        while(n>=0){
            s = String.fromCharCode(65 + (n % 26)) + s;
            n = Math.floor(n/26) - 1;
        }
        return s;
    }

    // Render column headers
    function renderColHeaders(){
        colHeadersEl.innerHTML = '<div style="width:50px"></div>';
        for(let c=0;c<COLS;c++){
            const el = document.createElement('div');
            el.className = 'col-header-cell';
            el.style.minWidth = '120px';
            el.textContent = colName(c);
            colHeadersEl.appendChild(el);
        }
    }

    // Render row headers
    function renderRowHeaders(){
        rowHeadersEl.innerHTML = '';
        for(let r=0;r<ROWS;r++){
            const el = document.createElement('div');
            el.className = 'row-header-cell';
            el.style.height = '32px';
            el.textContent = (r+1);
            rowHeadersEl.appendChild(el);
        }
    }

    // Render grid cells
    function renderGrid(){
        gridEl.innerHTML = '';
        for(let r=0;r<ROWS;r++){
            const rowEl = document.createElement('div');
            rowEl.className = 'row';
            for(let c=0;c<COLS;c++){
                const cell = document.createElement('div');
                cell.className = 'cell';
                cell.setAttribute('contenteditable', 'false');
                cell.dataset.r = r; cell.dataset.c = c;
                cell.textContent = data[r][c];
                cell.addEventListener('dblclick', onCellDblClick);
                cell.addEventListener('click', onCellClick);
                rowEl.appendChild(cell);
            }
            gridEl.appendChild(rowEl);
        }
    }

    let selected = {r:0,c:0};

    function clearSelection(){
        const prev = gridEl.querySelector('.cell.selected');
        if(prev) prev.classList.remove('selected');
    }

    function selectCell(r,c){
        clearSelection();
        const row = gridEl.children[r];
        if(!row) return;
        const cell = row.children[c];
        if(!cell) return;
        cell.classList.add('selected');
        selected = {r,c};
        formulaBar.value = data[r][c] || '';
        // scroll into view
        const rect = cell.getBoundingClientRect();
        const grect = gridEl.getBoundingClientRect();
        if(rect.top < grect.top) cell.scrollIntoView(true);
        if(rect.bottom > grect.bottom) cell.scrollIntoView(false);
    }

    function onCellClick(e){
        const r = parseInt(this.dataset.r,10);
        const c = parseInt(this.dataset.c,10);
        selectCell(r,c);
    }

    function onCellDblClick(e){
        this.setAttribute('contenteditable','true');
        this.classList.add('editing');
        this.focus();
        placeCaretAtEnd(this);
    }

    function placeCaretAtEnd(el){
        const range = document.createRange();
        const sel = window.getSelection();
        range.selectNodeContents(el);
        range.collapse(false);
        sel.removeAllRanges();
        sel.addRange(range);
    }

    // Commit edit on blur or Enter
    gridEl.addEventListener('focusout', function(e){
        const target = e.target;
        if(target && target.classList && target.classList.contains('cell')){
            if(target.isContentEditable){
                const r = parseInt(target.dataset.r,10);
                const c = parseInt(target.dataset.c,10);
                data[r][c] = target.textContent;
                target.setAttribute('contenteditable','false');
                target.classList.remove('editing');
                formulaBar.value = data[r][c] || '';
            }
        }
    }, true);

    // Keyboard navigation
    gridEl.addEventListener('keydown', function(e){
        if(e.key === 'ArrowRight'){ e.preventDefault(); selectCell(Math.min(ROWS-1,selected.r), Math.min(COLS-1,selected.c+1)); }
        else if(e.key === 'ArrowLeft'){ e.preventDefault(); selectCell(Math.min(ROWS-1,selected.r), Math.max(0,selected.c-1)); }
        else if(e.key === 'ArrowUp'){ e.preventDefault(); selectCell(Math.max(0,selected.r-1), selected.c); }
        else if(e.key === 'ArrowDown'){ e.preventDefault(); selectCell(Math.min(ROWS-1,selected.r+1), selected.c); }
        else if(e.key === 'Enter'){ e.preventDefault(); // start editing
            const row = gridEl.children[selected.r];
            const cell = row.children[selected.c];
            cell.setAttribute('contenteditable','true');
            cell.classList.add('editing');
            cell.focus();
            placeCaretAtEnd(cell);
        }
    });

    // formula bar editing
    formulaBar.addEventListener('keydown', function(e){
        if(e.key === 'Enter'){
            const val = formulaBar.value;
            data[selected.r][selected.c] = val;
            const cell = gridEl.children[selected.r].children[selected.c];
            cell.textContent = val;
        }
    });

    // initialize
    renderColHeaders();
    renderRowHeaders();
    renderGrid();
    selectCell(0,0);

})();
