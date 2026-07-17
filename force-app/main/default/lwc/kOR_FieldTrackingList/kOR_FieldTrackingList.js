import { LightningElement, api, wire, track} from 'lwc';

import { getRecord } from 'lightning/uiRecordApi';
import LOCALE from "@salesforce/i18n/locale";
import LANG from "@salesforce/i18n/lang";
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';

/* Apex Method */ 
import apexGetInitData  from '@salesforce/apex/KOR_UTIL_FieldTracking.getInitData';   // 후원자 정보 업데이트

/* Custom Label */
import KOR_MSG_RelatedListInfoBar from '@salesforce/label/c.KOR_MSG_RelatedListInfoBar';

export default class KOR_FieldTrackingList extends NavigationMixin(LightningElement) {

    /* Design 용도 */
    sObjectLabel;
    setIconName;
    /* DataTable 용도 */
    @track listData = [];
    listColumn = [];
    /* Validation 용도 */
    lastUpdate;
    isShowSpinner = true;
    @track viewMode = 'related';

    /* DataTable Infinite 로딩용도*/
    listCurrentData = [];
    bEnableLoading = true;
    maxDisplayRows = 10;
    loadMoreRows   = 10;
    loadMoreStatus;

    @api recordId;
    @api objectApiName = '';
    @track fields=[];
    
    // 현재 페이지정보 조회
    @wire(CurrentPageReference)
    pageRef(data){
        console.log('data : ', data);
        if(data.state.c__recordId && data.state.c__objectApiName)  {
            this.recordId = data.state.c__recordId;
            this.objectApiName = data.state.c__objectApiName;
            this.viewMode = 'all';
            this.initialize();
        }
    }

    @wire(getRecord, {recordId:'$recordId', fields:'$fields'})
    setGetRecordCallback({error, data}) {
        if(data) {
            this.initialize();
        }
    }

    connectedCallback() {
        console.log('recordId : ', this.recordId);
        console.log('objectApiName : ', this.objectApiName);
        if(this.objectApiName) {
            this.fields = [`${this.objectApiName}.Id`];
        }
    }

    /********** Event Handler **********/
    handleViewAll(event) {
        this.navigateToViewAllList();
    }

    handleRefresh(event) {
        this.initialize();
    }

    /********** Custom Function **********/
    initialize() {
        this.getInitData();
    }
    // 현재 레코드의 Field Tracking 리스트 조회
    getInitData() {
        this.isShowSpinner = true;
        apexGetInitData({'recordId': this.recordId})
        .then(result => {
            console.log(result.listData);
            this.listData   = result.listData;
            this.listColumn = result.listColumn; 
            this.sObjectLabel = result.sObjectLabel   
            try {
                this.listData.forEach(element => {
                    element.KOR_Modified_Date__c = this.foramtDatetime.format(new Date(element.KOR_Modified_Date__c));
                });
            }
            catch (e) {
                console.log('render error :  ' + e.message);
            }
            console.log('listInfoBar : ', this.listInfoBar);
            
        })
        .finally(() => {
            this.isShowSpinner  = false;
            this.bEnableLoading = false;
        });
    }

    navigateToViewAllList() {
        const pageref = {
            type: 'standard__webPage',
            attributes: {
                url: `/lightning/cmp/c__kOR_FieldTrackingList?c__recordId=${this.recordId}&c__objectApiName=${this.objectApiName}`
            }
        };

        this[NavigationMixin.Navigate](pageref);
        // try {
                
        //     this[NavigationMixin.Navigate]({
        //         // Pass in pageReference
        //         type: "standard__component",
        //         attributes: {
        //             // 컴포넌트 명
        //             componentName: "c__kOR_FieldTrackingList"
        //         },
        //         state: {
        //               c__recordId: this.recordId
        //             , c__objectApiName: this.objectApiName 
        //         },
        //     });
        // }
        // catch (e) {
        //     console.log(e.toSting());
        // }
    }
    
    /************ Getter ************/
    get totalRows() {
        return this.listData.length;
    }

    get isResultExist() {
        return this.totalRows > 0;
    }

    get isDisplayaleSizeOver() {
        return this.totalRows > this.maxDisplayRows;
    }
    
    get isRelatedMode() {
        return this.viewMode == 'related';
    }

    get displayItemLength () {
        return this.isDisplayaleSizeOver && this.isRelatedMode ? `${this.maxDisplayRows}+` : this.totalRows;
    }

    get headerText() {
        return `${this.sObjectLabel} Field Tracking (${this.displayItemLength})`; 
    }

    get listDisplayData() {
        let listDisplayData = [];

        if(this.listData && this.isRelatedMode) {
            listDisplayData = this.listData.slice(0, this.maxDisplayRows);
        }
        else {
            listDisplayData = this.listData;
        }
        return listDisplayData;
    }

    get listInfoBar () {
        let listInfoBarLabel = KOR_MSG_RelatedListInfoBar;
        let colIndex = this.listColumn.findIndex(item => { return item.fieldName == 'KOR_Modified_Date__c'});
        
        listInfoBarLabel = listInfoBarLabel.replace('{0}', this.displayItemLength);
        listInfoBarLabel = listInfoBarLabel.replace('{1}', this.listColumn[colIndex].label);
        listInfoBarLabel = listInfoBarLabel.replace('{2}', this.foramtDatetime.format(new Date()));
        return listInfoBarLabel;
    }

    get foramtDatetime() {
        return new Intl.DateTimeFormat(LOCALE,  {
            year: "numeric",
            month: "numeric",
            day: "numeric",
            hour: "numeric",
            minute: "numeric",
            second: "numeric"
        });
    }

}