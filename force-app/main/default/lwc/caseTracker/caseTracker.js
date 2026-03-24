import { LightningElement, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import getCases from '@salesforce/apex/CaseTrackerController.getCases';

const MIN_ROWS = 20; // keep table at least 20 rows tall (like the spreadsheet)

const DIFFICULTY_COLORS = {
    Easy    : 'badge badge-easy',
    Medium  : 'badge badge-medium',
    Hard    : 'badge badge-hard',
    Trivial : 'badge badge-trivial',
};

const STATUS_COLORS = {
    Closed            : 'status-closed',
    'In Progress'     : 'status-inprogress',
    'Pending Customer': 'status-pending',
    'Pending Bug'     : 'status-pending',
    New               : 'status-new',
};

export default class CaseTracker extends LightningElement {

    @track rows        = [];
    @track emptyRows   = [];
    @track isLoading   = true;
    @track error       = '';

    // Pass empty string so controller defaults to running user
    ownerId = '';

    connectedCallback() {
        this.loadCases();
    }

    handleRefresh() {
        this.isLoading = true;
        this.error     = '';
        this.loadCases();
    }

    loadCases() {
        getCases({ ownerId: this.ownerId })
            .then(data => {
                this.rows = data.map((r, idx) => ({
                    ...r,
                    rowClass   : idx % 2 === 0 ? 'row-even' : 'row-odd',
                    statusClass: STATUS_COLORS[r.status] || 'status-pending',
                    diffClass  : DIFFICULTY_COLORS[r.difficulty] || 'badge',
                }));
                this.buildEmptyRows();
                this.isLoading = false;
            })
            .catch(err => {
                this.error     = err.body ? err.body.message : String(err);
                this.isLoading = false;
            });
    }

    buildEmptyRows() {
        const filled = this.rows.length;
        const needed = Math.max(0, MIN_ROWS - filled);
        this.emptyRows = Array.from({ length: needed }, (_, i) => ({
            key : 'empty-' + i,
            sNo : filled + i + 1,
        }));
    }

    get totalCases()     { return this.rows.length; }
    get totalTime()      { return this.rows.reduce((s, r) => s + (r.timeSpent  || 0), 0); }
    get totalResponses() { return this.rows.reduce((s, r) => s + (r.responses  || 0), 0); }
}
