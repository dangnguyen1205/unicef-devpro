import { LightningElement, api } from 'lwc';

import SheetJS from '@salesforce/resourceUrl/SheetJS';
import { loadScript } from 'lightning/platformResourceLoader';
// 엑셀 업로드 양식 관리 정보 조회
import apexGetInitData  from '@salesforce/apex/KOR_UTIL_ExcelUpload.getInitData';
import apexSaveReturnRewardList from '@salesforce/apex/KOR_UTIL_ExcelUpload.saveReturnRewardList';
import apexGetLookupRecordMap from '@salesforce/apex/KOR_UTIL_ExcelUpload.getLookupRecordMapReward';

export default class Kor_excelUploadReturnDM extends LightningElement {

    /******************** 엑셀 업로드 공통 변수 ******************/
    // Required Variables
    @api templateCode; // todo 추후 사용값 변경 필요
    isShowSpinner = true;
    componentTitle        = '엑셀 업로드'; // 추후 필요 시 KOR_Template__c 내 필드로 관리
    componentSubTitle     = '리워드 반송 업로드'; // 추후 필요 시 KOR_Template__c 내 필드로 관리
    strAcceptedFormats    = [".xls", ".xlsx"]; // *Accepted formats for the excel file
    excelTemplate         = {}; // 엑셀 양식 관리 정보
    listTemplateVariable  = []  // 엑셀 양식 관리 변수 정보 
    mapTemplateLabelByApi = {}; // 엑셀 양식 변수 정보 Map (ex : {'contactId' : '후원자ID'})
    listExcelData         = []; // 업로드 된 엑셀 파일 내 Data row list
    listExcelDataLength   = 0;  // 업로드 된 엑셀 파일 내 Data row 길이
    currentBatchScope     = -1; //엑셀 insert chunking 처리 관련 변수 (현재 배치 진행 횟수)
    batchSize             = 30; //엑셀 insert chunking 처리 관련 변수 (한 트랙잭셔에서 처리하고자 하는 row 건ㅜ )
    maxChunkSize          = 0;  //엑셀 insert chunking 처리 관련 변수 (최대 배치 수행 횟수)
    startSlice            = 0;  //엑셀 insert chunking 처리 관련 변수 
    endSlice              = 0;  //엑셀 insert chunking 처리 관련 변수
    uploadStatus          = 'validation'; // 엑셀 업로드 진행 단계 관리 ('validation' : 유효성 검사 중 /   ) 
    // Optional Variables
    sampleFileId = null; // 다운로드용 샘플 엑셀 양식 (ContentDocumentId)
    mapPicklistOption = {}; // picklist option validation을 위함 
    // Dynamic Variables (사용처와 필요에 따라 Custom 추가하여 사용)
    mapContactId  = {};  // 후원자번호로 조회된 Contact Record
    mapCampaignId = {};  // 캠페인코드로 조회된 Contact Record
    mapRewardId   = {};  // 리워드코드로 조회된 Contact Record
    mapRewardHistoryId = {};  // 리워드코드로 조회된 Contact Record
    dataErrorDetail = [];
    isShowSpinner = true;

    // init
    connectedCallback() {
        console.log('lwc page~ : ', this.templateCode);
        this.initialisze_JS();
    }

    /**************** Initialize Functions ****************/
    initialisze_JS () {
        loadScript(this, SheetJS)
        .then(() => {
            console.log('Script loaded successfully');
            this.getInitDatas();
        })
        .catch(errors => {
            console.log('Error Loading Script');
            console.log(errors);
        })
    }

    // 데이터 관련 변수 초기화 (엑셀 파일 변경 시 수행)
    initialize () {
        this.dataErrorDetail      = []; 
        this.listExcelData        = [];
        // this.mapContactId         = {};
        // this.mapCampaignId        = {};
        // this.mapRewardId          = {};
        this.mapRewardHistoryId = {};
        this.currentBatchScope    = -1;
        this.maxChunkSize         = 0;
        this.listExcelDataLength  = 0;
        this.startSlice           = 0;
        this.endSlice             = 0;
        this.uploadStatus         = 'validation';
    }

    // 유효 파일 검증을 위한 엑셀 업로드 양식 조회
    getInitDatas () {
        let templateCode = this.templateCode;
        apexGetInitData({templateCode})
        .then(result => {
            console.log('result : ', result);
            this.sampleFileId = result.sampleFileId;
            this.listTemplateVariable = result.listTemplateVariable;

            this.listTemplateVariable.forEach(item => {
                this.mapTemplateLabelByApi[item.KOR_Variable_Api__c] = item.KOR_Variable_Label__c;
                this.isShowSpinner = false;
            });
        })
        .catch(error => {
            console.log('getInitDatas error : ', error);
        })
        .finally(() => {
            this.isShowSpinner = false;
        })
    }


    /******************* Event Handler ******************/
    // '업로드' 버튼 클릭 시 수행 함수
    handleExcelUploadClick (event) {
        console.log('handleExcelUploadClick access~');
    }

    // '양식 다운로드' 버튼 클릭 시 수행
    handleTemplateFileDownload (event) {
        if(!this.sampleFileId){
            alert('등록된 리워드 반송 엑셀 업로드 양식이 없습니다.');
            return false;
        }
        window.location.href = `/sfc/servlet.shepherd/document/download/${this.sampleFileId}`;
    }

    // 업로드 파일 변경 시 수행 함수
    handleUploadFinished (event) {
        console.log('handleUploadFinished access');
        const files = this.refs.excelFileUploader.files;
        if(!files || files.length == 0) {
            alert('파일이 업로드되지 않았습니다.'); // todo : alert -> toast
            return false;
        }
        this.initialize();
        this.readUploadedExcelFile(files);
    }

    /**************** Excel File Reading ****************/
    readUploadedExcelFile(files) {
        let excelFile  = files[0];
        this.isShowSpinner = true;

        let fileReader = new FileReader();
        console.log('fileReader access');

        fileReader.onload = event => {
            try {
                let data = event.target.result;
                let workbook = XLSX.read(data, {type: "binary", cellDates: true, cellNF: false, cellText: false});
                console.log('line 73 access');
                // 해당 엑셀 파일 내 첫 번째 시트를 가져온다.
                let firstSheet = workbook.SheetNames[0]; 
                // 해당 엑셀 파일 내 첫 번째 시트의 데이터를 가져온다. 
                let workSheet  = workbook.Sheets[firstSheet]; 
                console.log('line 78 access');
                // 첫번째 시트 전체 범위 설정
                let range = XLSX.utils.decode_range(workSheet['!ref']); 
                // start row index
                range.s.r = 0; // 필요 시 추후 필드 전환
                // start col index
                range.s.c = 0; // 필요 시 추후 필드 전환
                console.log('line 85 access');
                let new_range = XLSX.utils.encode_range(range);
                let column_names = this.listTemplateVariable.map(item => item.KOR_Variable_Api__c);
                console.log('line 88 access column_names : ', column_names);
                // 엑셀 시트 내 데이터를 json으로 변환한다.
                let jsonSheet = XLSX.utils.sheet_to_json(workSheet, {header : column_names, range : new_range, dateNF : "YYYY-MM-DD", raw : false});
                console.log('line 91 access');
                if(!this.isValidateExcelFile(jsonSheet)) {
                    this.initialize();
                    this.isShowSpinner = false;
                    return false;
                }
                console.log('line 95 access');
                // 첫 번째 행(헤더)를 제거한다.
                jsonSheet.shift(); 
                this.listExcelData = jsonSheet;
                this.listExcelDataLength = jsonSheet.length;

                if(this.listExcelDataLength < this.batchSize) {
                    this.batchSize = this.listExcelDataLength;
                }
                this.retrieveExcelLookupData();
            }
            catch (innerErr) {
                console.log('fileReader.onload error : ', innerErr.message)
            }
        };
        
        fileReader.onerror = function(ex) {
            this.error = ex;
        };

        fileReader.readAsArrayBuffer(excelFile);
    }

    isValidateExcelFile (excelSheet) {
        let isValid = true;
        try {
            if(excelSheet.length <= 1) {
                alert('하나 이상의 리워드 반송 정보를 입력해주세요.');
                isValid = false;
            }
            else {
                let excelHeader    = null;
                let templateHeader = null;
                let sheetHeader    = excelSheet[0];

                for(var idx in this.listTemplateVariable) {
                    excelHeader = this.listTemplateVariable[idx].KOR_Variable_Label__c;
                    templateHeader = sheetHeader[this.listTemplateVariable[idx].KOR_Variable_Api__c];
                    
                    if(excelHeader != templateHeader) {
                        isValid = false;
                        alert('잘못된 양식입니다.업로드 된 엑셀 파일을 확인해주세요.');
                        break;
                    }
                }
            }
        }
        catch (e) {
            console.log('isValidateExcelFile error : ', e.message);
            return false;
        }

        return isValid;
    }

    /**************** Validation Functions ****************/
    retrieveExcelLookupData () {
        // let listContactId = new Set([]); // 후원자 번호 List
        // let listCampaignCode = new Set([]); // 주민등록번호 List
        // let listRewardCode = new Set([]); // 주민등록번호 List

        let listRewardHistoryKey = [];

        this.listExcelData.forEach(data => {
            // if(data.contactId) {
            //     data.contactId = data.contactId.trim();
            //     listContactId.add(data.contactId);
            // }
            // if(data.campaignCode) {
            //     data.campaignCode = data.campaignCode.trim();
            //     listCampaignCode.add(data.campaignCode);
            // }
            // if(data.rewardCode) {
            //     data.rewardCode = data.rewardCode.trim();
            //     listRewardCode.add(data.rewardCode);
            if(data.contactId && data.campaignCode && data.rewardCode) {
                data.rewardHistoryKey = `${data.contactId}#${data.rewardCode}#${data.campaignCode}`;
                listRewardHistoryKey.push(data.rewardHistoryKey );
            }
        });

        let paramMap = {listRewardHistoryKey};
        
        console.log('listRewardHistoryKey : ' + listRewardHistoryKey);
        apexGetLookupRecordMap(paramMap)
        .then(result => {
            // this.mapContactId  = result.mapContactId;
            // this.mapCampaignId = result.mapCampaignId;
            // this.mapRewardId   = result.mapRewardId;
            // console.log('mapContactId  : ', this.mapContactId);
            // console.log('mapCampaignId : ', this.mapCampaignId);
            // console.log('mapRewardId   : ', this.mapRewardId);
            console.log('apexGetLookupRecordMap result  : ', result);

            this.mapRewardHistoryId = result;
            console.log('mapRewardHistoryId  : ', this.mapRewardHistoryId);

            this.validateExcelDatas();
        })
        .catch(error => {
            alert('에러가 발생했습니다. 관리자에게 문의해 주세요.')
        });   
    }

    
    validateExcelDatas () {
        // 업로드 한 후원금액 총액 계산
        for(let i = 0; i < this.listExcelDataLength; i++) {
            this.listExcelData[i].idx = (i + 1);
            this.fnDataWrapperInitialize(this.listExcelData[i]);
            // [유효성 검증] 필수값 누락 체크
            this.fnRequiredMissingCheck(this.listExcelData[i]);
            // [유효성 검증] Lookup 항목 (후원자ID) 존재 여부 체크
            this.fnLookupDataExistCheck(this.listExcelData[i]);
            // [유효성 검증] 사용자 입력 오류 체크
            this.fnDataFormatValidation(this.listExcelData[i]);
            // 대시, 공백 제거 등 필요 항목에 대하여 데이터 재가공 및 기본값 세팅
            this.fnDataRefine(this.listExcelData[i]);
        }

        if(!this.isInsertableDatas()) {
            this.uploadStatus  = 'failed';
            this.isShowSpinner = false;
            return false;
        }
        console.log('save before');
        this.uploadStatus = 'insertBatch';
        this.saveBatchChunking();
    }

    fnDataWrapperInitialize(data) {
        data.result = '대기';
        data.resultDetail = [];
    }

    fnRequiredMissingCheck(data) {
        try {
            // '후원자ID'필수
            if(!data.contactId) {
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['contactId']}' 입력 필수`);
            }
            // '리워드코드'
            if(!data.rewardCode) {
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['rewardCode']}' 입력 필수`);
            }
            // '캠페인코드'
            if(!data.campaignCode) {
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['campaignCode']}' 입력 필수`);
            }
            // '캠페인코드'
            if(!data.returnDate) {
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['returnDate']}' 입력 필수`);
            }
        }
        catch (e) {
            console.log('fnRequiredMissingCheck error : ', e.message);
        }
    }

    // 입력항목의 유형이 Lookup인 경우, 입력 값으로 존재한 Record가 있는지 확인한다. 없을 경우 false
    fnLookupDataExistCheck (data) {
        try {
            // 후원자 ID가 입력되었을 경우
            if(data.contactId) {
                // 해당 후원자 번호로 조회되는 Contact 레코드가 없을 경우 error
                if(!this.mapRewardHistoryId[data.rewardHistoryKey]) {
                    data.result = '입력오류';
                    data.resultDetail.push(`해당 정보로 조회되는 리워드 발송 이력이 없습니다.`);
                }
                // if(!this.mapCampaignId[data.campaignCode]) {
                //     data.result = '입력오류';
                //     data.resultDetail.push(`존재하지 않는 '${this.mapTemplateLabelByApi['mapCampaignId']}'`);
                // }
                // if(!this.mapRewardId[data.rewardCode]) {
                //     data.result = '입력오류';
                //     data.resultDetail.push(`존재하지 않는 '${this.mapTemplateLabelByApi['mapRewardId']}'`);
                // }
            }
        }
        catch(e) {
            console.log('fnLookupDataExistCheck error : ', e.message);
        }
    }
    
    fnDataFormatValidation (data) {
        try {
            // '작업일자' 형식 오류 시
            if(data.returnDate && !new RegExp(/^((18|19|20)\d\d)?([-/.])?(\s)*([1-9]|0[1-9]|1[012])([-/.])?(\s)*([1-9]|0[1-9]|[12][0-9]|3[01])$/).test(data.returnDate)){
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['returnDate']}' 형식 오류 (YYYY-MM-DD 입력 요망)`);
            }
        }
        catch(e) {
            console.log('fnDataFormatValidation error : ', e.message);
        }
    }

    fnDataRefine (data) {
        try {
            if(data.result == '입력오류') {
                return false;
            }
            console.log('rewardHistoryKey : ' + data.rewardHistoryKey);
            if(data.rewardHistoryKey) {
                data.rewardHistoryRecordId = this.mapRewardHistoryId[data.rewardHistoryKey];
            }
            console.log('rewardHistoryRecordId : ' + data.rewardHistoryRecordId);
            // if(data.contactId) {
            //     data.contactRecordId = this.mapContactId[data.contactId].Id;
            // }
            // if(data.campaignCode) {
            //     data.campaignRecordId = this.mapCampaignId[data.campaignCode].Id;
            // }
            // if(data.rewardCode) {
            //     data.rewardRecordId = this.mapRewardId[data.rewardCode].Id;
            // }
        }
        catch(e) {
            console.log('fnDataRefine eror : ', e.message);
        }
    }

    isInsertableDatas () {
        let isValid = true;
        try {
            let errorRowLength = this.listExcelData.filter(item => item.result == '입력오류').length;
            // 입력오류 행이 존재할 경우 에러 처리한다.
            if(errorRowLength > 0){
                this.dataErrorDetail.push(`전체 ${this.listExcelDataLength} 건 중 ${this.errorRowLength} 건이 '입력오류'이므로 상세 사유를 확인해주세요.`);
                isValid = false;
            }
        }
        catch(e) {
            console.log('isInsertableDatas error : ', e.message);
            return false;
        }
        console.log('isInsertableDatas finished');
        return isValid;
    }

    /**************** Business Logic ****************/
    saveBatchChunking () {
        try  {
            this.currentBatchScope += 1;
            this.maxChunkSize = Math.ceil(this.listExcelDataLength / this.batchSize);
            this.startSlice   = this.batchSize * this.currentBatchScope;
            this.endSlice     = (this.currentBatchScope < this.maxChunkSize) ? (this.startSlice + this.batchSize) : this.listExcelDataLength;

            if(this.endSlice > this.listExcelDataLength) {
                this.endSlice = this.listExcelDataLength;
            }

            if(this.currentBatchScope > this.maxChunkSize) {
                alert('리워드 반송 업로드가 완료되었습니다');
                this.uploadStatus  = 'complete';
                this.isShowSpinner = false;
                return false;
            }
            this.handleExcelDatas();
        }
        catch(e) {
            console.log('saveBatchChunking error : ', e.message);
        }
    }

    handleExcelDatas() {
        try {
            let listInsertExcelDatas = [];
            listInsertExcelDatas = this.listExcelData.filter(target => (target.result == '대기' && target.idx > this.startSlice && target.idx <= this.endSlice));

            if(listInsertExcelDatas && listInsertExcelDatas.length > 0) {
                this.saveExcelDataList(listInsertExcelDatas);
            }
            else {
                this.saveBatchChunking();
            }
        } catch (e) {
            console.log('handleExcelDatas error : ', e.message);
        }
    }

    saveExcelDataList(listExcelDatas) {

        apexSaveReturnRewardList({listExcelDatas})
        .then(result => {
            console.log('apexSaveMatchingGiftList result : ', result);
            try {
                for(var idx in result) {
                    let targetIdx = this.listExcelData.findIndex(target => (target.idx == result[idx].idx)); 
                    this.listExcelData[targetIdx] = result[idx];
                }
                this.saveBatchChunking();
            }
            catch (e) {
                console.log('apexSaveReturnRewardList error : ', e.message);
            }
        })
        .catch(errors => {
            alert('saveExcelDataList error!')
        });
    }

    
    /******************* 화면 변수 *******************/
    // 화면 변수 (render)
    get isExcelDataExist () {
        let result = this.listExcelData && this.listExcelData.length > 0;
        return result;
    }
    
    get alertContainer() {
        switch (this.uploadStatus) {
            case 'validation', 'insertBatch', 'failed' :
                return 'slds-notify slds-notify_alert slds-theme_alert-texture slds-theme_warning';
            case 'complete' : 
                return `slds-notify slds-notify_alert slds-theme_alert-texture slds-theme_success`;
        }
    }

    get alertType () {
        return 'Warning';
    }
    
    get alertIconType () {
        return 'utility:warning';
    }

    get alertMessage () {
        let failedDataLength = this.listExcelData.filter(item => (item.result == '실패')).length;
        switch (this.uploadStatus) {
            case 'validation' :
                return '리워드 반송 정보 유효성 검사 진행 중입니다. 잠시만 기다려주세요.';
            case 'insertBatch' : 
                return `리워드 반송 업로드 진행 중입니다. 잠시만 기다려 주세요. (진행률 : ${this.endSlice}/${this.listExcelDataLength})`;
            case 'complete' :
                if(failedDataLength == 0) {
                    return `업로드가 완료되었습니다. 전체 ${this.listExcelDataLength} 건의 리워드 반송 이력이 업데이트 되었습니다.`;
                }
                else {
                    return `업로드가 완료되었습니다. 전체 ${this.listExcelDataLength} 건 중 ${failedDataLength} 건이 실패되었으므로 상세 사유를 확인해주세요.`;
                }
            case 'failed' : 
                return '엑셀 업로드를 실패했습니다. 상세 사유는 아래를 확인해 주세요.';
        }
    }

    get isUploadFailed() {
        return this.uploadStatus == 'failed'; 
    }

}