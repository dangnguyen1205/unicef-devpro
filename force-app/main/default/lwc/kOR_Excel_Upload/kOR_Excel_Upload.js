import { LightningElement, api } from 'lwc';
import SheetJS from '@salesforce/resourceUrl/SheetJS';
import { loadScript } from 'lightning/platformResourceLoader';
import apexGetExcelTemplateInfo   from '@salesforce/apex/KOR_UTIL_ExcelUpload.getExcelTemplateInfo';
import apexSaveCertificateRequest from '@salesforce/apex/KOR_UTIL_ExcelUpload.saveCertificateRequest';
import apexGetLookupRecordMap     from '@salesforce/apex/KOR_UTIL_ExcelUpload.getLookupRecordMap';

export default class KOR_Excel_Upload extends LightningElement {
    // parameter
    @api sObjName;

    sampleFileId;

    // 화면 출력 관련 변수
    isShowSpinner     = true;
    componentTitle    = 'Excel Upload'
    componentSubTitle = '기부금영수증 일괄 등록';
    uploadStatus      = 'validation';

    // 엑셀 데이터 테이블 관련 변수
    listTemplateVariable = [];
    mapTemplateValByApi = {};
    mapTemplateLabelByApi = {};

    //  엑셀 업로드 이벤트 제어 변수
    strAcceptedFormats = ['.xls', '.xlsx']; // 업로드 가능 엑셀 포맷 리스트
    
    // 엑셀 내 사용자 입력 행 데이터 리스트
    excel_datas = [];
    excel_datas_length = 0;
    
    //엑셀 insert chunking 처리 관련 변수
    currentBatchScope = -1;
    batchSize    = 30;
    maxChunkSize = 0;
    startSlice   = 0;
    endSlice     = 0;

    connectedCallback () {
        this.initialisze_JS();
        this.getExcelTemplateInfo();
    }

    // 데이터 관련 변수 초기화 (엑셀 파일 변경 시 수행)
    initialize () {
        this.excel_datas        = [];
        this.mapContactId       = {}; // 후원자번호 기반 Contact Record 맵
        this.mapDonationId      = {}; // 상품명 기반 Product__c Record 맵
        this.currentBatchScope  = -1;
        this.maxChunkSize       = 0;
        this.excel_datas_length = 0;
        this.startSlice         = 0;
        this.endSlice           = 0;
        this.uploadStatus       = 'validation';
    }
    

    initialisze_JS () {
        loadScript(this, SheetJS)
        .then(() => {
            console.log('Script loaded successfully');
        })
        .catch(errors => {
            console.log('Error Loading Script');
            console.log(errors);
        })
    }
    
    /**************** Event Handler ****************/
    // '업로드' 버튼 클릭 시 수행 함수
    handleTemplateFileDownload (event) {
        if(!this.sampleFileId){
            alert('등록된 기부금영수증 엑셀 업로드 양식이 없습니다.');
            return false;
        }

        window.location.href = `/sfc/servlet.shepherd/document/download/${this.sampleFileId}`;
    }

    handleExcelUploadClick (event) {
        console.log('handleExcelUploadClick access~');
    }
    
    // 업로드 파일 변경 시 수행 함수
    handleUploadFinished (event) {
        console.log('handleUploadFinished access');
        try {
            const files = this.refs.excelFileUploader.files;
            console.log('files : ', files.length);
            if(!files || files.length == 0) {
                alert('파일이 업로드되지 않았습니다.');
                return false;
            }
            this.initialize();
            this.readUploadedExcelFile(files);
        }
        catch (e) {
            console.log('handleUploadFinished error : ', e.message);
        }
    }
    
    /**************** Excel Reading ****************/
    readUploadedExcelFile(files) {
        console.log('readUploadedExcelFile access');
        try {
            let excelFile  = files[0];
            this.isShowSpinner = true;

            let fileReader = new FileReader();
            console.log('fileReader access');

            fileReader.onload = event => {
                try {
                    console.log('fileReader.onload access');
                    let data = event.target.result;
                    console.log('fileReader.onload access data : ', data);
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
                    console.log('line 88 access');
                    // 엑셀 시트 내 데이터를 json으로 변환한다.
                    let jsonSheet = XLSX.utils.sheet_to_json(workSheet, {header : column_names, range : new_range, dateNF : "YYYY-MM-DD", raw : false});
                    console.log('line 91 access');
                    if(!this.isValidateExcelFile(jsonSheet)) {
                        return false;
                    }
                    console.log('line 95 access');
                    // 첫 번째 행(헤더)를 제거한다.
                    jsonSheet.shift(); 
                    this.excel_datas = jsonSheet;
                    this.excel_datas_length = jsonSheet.length;

                    if(this.excel_datas_length < this.batchSize) {
                        this.batchSize = this.excel_datas_length;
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
        catch (e) {
            console.log('readUploadedExcelFile error : ', e.message)
        }
        
    }
    
    /**************** Initialize Functions ****************/
    getExcelTemplateInfo() {
        apexGetExcelTemplateInfo({'sObjName' : 'KOR_Certificate_Issuerance_History__c'})
        .then(result => {
            console.log('getExcelTemplateInfo result.sampleFileId : ', result.sampleFileId);
            this.sampleFileId = result.sampleFileId;
            this.listTemplateVariable = result.listTemplateVariable;

            this.listTemplateVariable.forEach(item => {
                this.mapTemplateValByApi[item.KOR_Variable_Api__c] = item;
                this.mapTemplateLabelByApi[item.KOR_Variable_Api__c] = item.KOR_Variable_Label__c;
                this.isShowSpinner = false;
            });
            console.log('getExcelTemplateInfo this.listTemplateVariable : ', JSON.stringify(this.listTemplateVariable));
        })
        .catch(error => {});

    }

    
    /**************** Business Logic ****************/
    mapContactId = {};
    mapPicklistOption = {};

    retrieveExcelLookupData () {
        // Contact Id 조회
        let contactIds  = new Set([]);

        this.excel_datas.forEach(item => {
            item.contactId = item.contactId.trim();
            contactIds.add(item.contactId);
        });

        let paramMap = {'contactIds' : [...contactIds]};

        apexGetLookupRecordMap({paramMap})
        .then(result => {
            this.mapContactId = result.mapContactId;
            this.mapPicklistOption = result.mapPicklistOption;
            this.validateExcelDatas();
        })
        .catch(error => {});
    }

    saveBatchChunking () {
        try {
            this.currentBatchScope += 1;
            this.maxChunkSize = Math.ceil(this.excel_datas_length / this.batchSize);
            this.startSlice   = this.batchSize * this.currentBatchScope;
            this.endSlice     = (this.currentBatchScope < this.maxChunkSize) ? (this.startSlice + this.batchSize) : this.excel_datas_length;

            if(this.endSlice > this.excel_datas_length) {
                this.endSlice = this.excel_datas_length;
            }
            console.log(`saveBatchChunking~ currentBatchScope : ${this.currentBatchScope} / maxChunkSize : ${this.maxChunkSize}`);

            if(this.currentBatchScope > this.maxChunkSize) {
                alert('기부금 영수증 발급 신청 업로드가 완료되었습니다');
                this.uploadStatus  = 'complete';
                this.isShowSpinner = false;
                return false;
            }
            console.log('line 162 access');
            this.handleSaveCertificate();
        }
        catch (e) {
            console.log('saveBatchChunking error : ', e.message);
        }
    }

    handleSaveCertificate() {
        try {
            console.log('this.excel_datas : ', JSON.stringify(this.excel_datas));

            let listInsertExcelDatas = [];
            listInsertExcelDatas = this.excel_datas.filter(target => (target.result == '대기' && target.idx > this.startSlice && target.idx <= this.endSlice));

            console.log('listInsertExcelDatas : ', JSON.stringify(listInsertExcelDatas));

            if(listInsertExcelDatas && listInsertExcelDatas.length > 0) {
                this.saveCertificateRequest(listInsertExcelDatas);
            }
            else {
                this.saveBatchChunking();
            }
        }
        catch (e) {
            console.log('handleSaveCertificate error : ', e.message);
        }
    }

    saveCertificateRequest(listExcelDatas) {
        console.log('saveCertificateRequest access');
        try {
            apexSaveCertificateRequest({listExcelDatas})
            .then(result => {
                console.log('apexSaveCertificateRequest result : ', result);
                try {
                    for(var idx in result) {
                        let targetIdx = this.excel_datas.findIndex(target => (target.idx == result[idx].idx)); 
                        this.excel_datas[targetIdx] = result[idx];
                    }
                    this.saveBatchChunking();
                }
                catch (e) {
                    console.log('apexSaveCertificateRequest error : ', e.message);
                }
            })
            .catch(errors => {
                alert('saveCertificateRequest error!')
            });
        }
        catch(e) {
            console.log('saveCertificateRequest error : ', e.message);
        }
    }

    /**************** Validation Functions ****************/
    isValidateExcelFile (excelSheet) {
        let isValid = true;

        console.log('excelSheet.length : ', excelSheet.length);
        if(excelSheet.length <= 1) {
            alert('하나 이상의 기부금 영수증 발급 신청 정보를 입력해주세요.');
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
        return isValid;
    }

    // 엑셀 행 별 입력 오류 유효성
    validateExcelDatas () {
        
        for(let i = 0; i < this.excel_datas.length; i++) {
            try {
                this.excel_datas[i].idx = (i + 1);
                this.fnDataWrapperInitialize(this.excel_datas[i]);
                // [유효성 검증] 필수값 누락 체크
                this.fnRequiredMissingCheck(this.excel_datas[i]);
                // [유효성 검증] Lookup 항목 (후원자Id, 후원금 Id) 존재 여부 체크
                this.fnLookupDataExistCheck(this.excel_datas[i]);
                // [유효성 검증] 사용자 입력 오류 체크
                this.fnDataFormatValidation(this.excel_datas[i]);
                // 대시, 공백 제거 등 필요 항목에 대하여 데이터 재가공 및 기본값 세팅
                this.fnDataRefine(this.excel_datas[i]);
                console.log('this.excel_datas[i] : ', JSON.stringify(this.excel_datas[i]));
            }
            catch (e) {
                console.log('validateExcelDatas error : ', e.message);
            }
        }

        // 입력오류 행이 있는지 확인
        let errorRowLength = this.excel_datas.filter(item => item.result == '입력오류').length;

        if(errorRowLength > 0){
            this.uploadStatus = 'invalid';
            alert('입력 오류가 존재합니다. 데이터를 확인해주세요.');
            this.isShowSpinner = false;
            return false;
        }
        console.log('errorRowLength : ', errorRowLength);
        
        this.uploadStatus = 'insertBatch';
        this.saveBatchChunking();
    }

    fnDataWrapperInitialize (data) {
        data.result = '대기';
        data.resultDetail = [];
    }

    fnRequiredMissingCheck (data) {
        if(!data.contactId) {
            data.result = '입력오류';
            data.resultDetail.push(`${this.mapTemplateLabelByApi['contactId']} 필수`);
        }
        if(!data.applicantName) {
            data.result = '입력오류';
            data.resultDetail.push(`${this.mapTemplateLabelByApi['applicantName']} 필수`);
        }
        if(!data.donorRegNo) {
            data.result = '입력오류';
            data.resultDetail.push(`${this.mapTemplateLabelByApi['donorRegNo']} 필수`);
        }
        if(data.requestDM && data.requestDM == 'OK' && !data.address) {
            data.result = '입력오류';
            data.resultDetail.push(`${this.mapTemplateLabelByApi['address']} 필수`);
        }
        if(!data.recipientName) {
            data.result = '입력오류';
            data.resultDetail.push(`${this.mapTemplateLabelByApi['recipientName']} 필수`);
        }
        if(data.requestDM && data.requestDM == 'OK' && !data.recipientAddress) {
            data.result = '입력오류';
            data.resultDetail.push(`${this.mapTemplateLabelByApi['recipientAddress']} 필수`);
        }
        if(data.requestDM && data.requestDM == 'OK' && !data.zipCode) {
            data.result = '입력오류';
            data.resultDetail.push(`${this.mapTemplateLabelByApi['zipCode']} 필수`);
        }
        if(data.requestEmail && data.requestEmail == 'OK' && !data.email) {
            console.log('requestEmail missing : ', data.requestEmail);
            data.result = '입력오류';
            data.resultDetail.push(`${this.mapTemplateLabelByApi['email']} 필수`);
        }
        if(data.requestFax && data.requestFax == 'OK' && !data.fax) {
            console.log('requestFax missing : ', data.requestFax);
            data.result = '입력오류';
            data.resultDetail.push(`${this.mapTemplateLabelByApi['fax']} 필수`);
        }
        if(!data.donationCloseDate) {
            data.result = '입력오류';
            data.resultDetail.push(`${this.mapTemplateLabelByApi['donationCloseDate']} 필수`);
        }
        if(!data.donationAmount) {
            data.result = '입력오류';
            data.resultDetail.push(`${this.mapTemplateLabelByApi['donationAmount']} 필수`);
        }
        if(!data.isStatutory) {
            data.result = '입력오류';
            data.resultDetail.push(`${this.mapTemplateLabelByApi['isStatutory']} 필수`);
        }
        if(!data.requestFax && !data.requestDM && !data.requestEmail) {
            data.result = '입력오류';
            data.resultDetail.push(`${this.mapTemplateLabelByApi['requestDM']}, ${this.mapTemplateLabelByApi['requestEmail']}, ${this.mapTemplateLabelByApi['requestFax']} 중 택일 필수`);
        }
    }

    fnLookupDataExistCheck (data) {
         if(!data.contactId || !this.mapContactId[data.contactId]) {
            data.result = '입력오류';
            data.resultDetail.push(`존재하지 않는 ${this.mapTemplateLabelByApi['contactId']}`);
        }
    }

    fnDataFormatValidation (data) {
        // this.fnOptionValidation(data);
        // '이메일' 형식 오류 시
        if(data.email && !new RegExp(/^[0-9a-zA-Z]([-_.]?[0-9a-zA-Z]?)*@[0-9a-zA-Z]([-_.]?[0-9a-zA-Z]?)*\.[a-zA-Z]([\.]?[a-zA-Z]?)*$/).test(data.email)){
            data.result = '입력오류';
            data.resultDetail.push('이메일 입력 형식 오류');
        }
        // '시작일' 형식 오류 시
        if(data.closeDate && !new RegExp(/^((18|19|20)\d\d)?([-/.])?(\s)*([1-9]|0[1-9]|1[012])([-/.])?(\s)*([1-9]|0[1-9]|[12][0-9]|3[01])$/).test(data.closeDate)){
            data.result = '입력오류';
            data.resultDetail.push('납부일자 형식 오류 (YYYY-MM-DD)');
        }
        // '주민등록번호' 형식 오류 시
        if(data.donorRegNo && !new RegExp(/^[0-9]{6}[-]+[0-9]{7}$/).test(data.donorRegNo)) {
            data.result = '입력오류';
            data.resultDetail.push("주민등록번호 형식 오류 ('-' 포함 전체 입력)");
        }
    }

    
    fnOptionValidation (data) {
        // try {
        //     Object.entries(data).forEach(target => {

        //         let [key, value] = target;
        //         key = key.toLowerCase();

        //         if(this.mapPicklistOption[key] && value){

        //             let wrapperAPIVal = this.mapPicklistOption[key][value];
        //             if(!wrapperAPIVal) {
        //                 data.result = '입력오류';
        //                 data.resultDetail.push(`잘못된 ${this.mapExcelHeader[key]} 값`);
        //             }
        //             else {
        //                 switch (key) {
        //                     case 'isStatutory':
        //                         data.isStatutoryAPI = wrapperAPIVal;
        //                         break;
        //                 }
        //             }
        //         }
        //     });
        // }
        // catch (e) {
        //     console.log('fnOptionValidation error : ', e.message);
        //     data.result = 'Exception';
        //     data.resultDetail.push(e.message);
        // }
    }

    fnDataRefine (data) {
        if(data.result == '입력오류') {
            return false;
        }
        if (data.contactId) {
            data.matchedContactId = this.mapContactId[data.contactId] ? this.mapContactId[data.contactId].Id : null;
        }
        // 발송 방법 : 팩스
        data.requestFax = data.requestFax && data.requestFax == 'OK' ? true : false;
        // 발송 방법 : 우편
        data.requestDM  = data.requestDM  && data.requestDM  == 'OK' ? true : false;
        // 발송 방법 : 이메일
        data.requestEmail = data.requestEmail && data.requestEmail == 'OK' ? true : false;
    }

    // 화면 변수 (render)
    get isExcelDataExist () {
        let result = this.excel_datas && this.excel_datas.length > 0;
        return result;
    }
    
    get alertContainer() {
        switch (this.uploadStatus) {
            case 'validation', 'insertBatch', 'invalid' :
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
        let failed_datas_length = this.excel_datas.filter(item => item.result == '실패').length;
        switch (this.uploadStatus) {
            case 'validation' :
                return '기부금영수증 발급 요청 유효성 검사 진행 중입니다. 잠시만 기다려주세요.';
            case 'insertBatch' : 
                return `기부금영수증 발급 요청 업로드 진행 중입니다. 잠시만 기다려 주세요. (진행률 : ${this.endSlice}/${this.excel_datas_length})`;
            case 'complete' :
                if(failed_datas_length == 0) {
                    return `업로드가 완료되었습니다. 전체 ${this.excel_datas_length} 건의 증명서 발급요청이 생성되었습니다.`;
                }
                else {
                    return `업로드가 완료되었습니다. 전체 ${this.excel_datas_length} 건 중 ${failed_datas_length} 건이 실패되었으므로 상세 사유를 확인해주세요.`;
                }
            case 'invalid' :
                return `유효성 검사 결과 전체 ${this.excel_datas_length} 건 중 ${this.failed_datas_length} 건이 실패되었으므로 상세 사유를 확인해주세요.`;
        }
    }

}