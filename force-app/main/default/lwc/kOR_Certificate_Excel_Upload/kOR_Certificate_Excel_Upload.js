import { LightningElement, api, wire } from "lwc";
import SheetJS from '@salesforce/resourceUrl/SheetJS';

import { loadScript } from 'lightning/platformResourceLoader';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecord, getFieldValue, notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
// 엑셀 업로드 양식 관리 정보 조회
import apexGetInitData   from '@salesforce/apex/KOR_UTIL_ExcelUpload.getInitData';
// 엑셀 업로드 데이터 chunk insert 
import apexSaveMatchingGiftList from '@salesforce/apex/KOR_UTIL_ExcelUpload.saveMatchingGiftList';
// 엑셀 내 후원자 정보 조회 (by '후원자ID'...)
import apexGetLookupRecordMap from '@salesforce/apex/KOR_UTIL_ExcelUpload.getLookupRecordMap';
// 엑셀 내 후원자 정보 조회 (by '후원자ID')
import apexUpdateOriginDonation from '@salesforce/apex/KOR_UTIL_ExcelUpload.updateOriginDonation';

import DONATION_AMOUNT  from '@salesforce/schema/Opportunity.Amount';
import DONATION_CLOSE_DATE  from '@salesforce/schema/Opportunity.CloseDate';
import DONATION_IS_STATUTORY  from '@salesforce/schema/Opportunity.KOR_Is_Statutory_Donation__c';

export default class KOR_Excel_Upload extends LightningElement {
    /******************** 엑셀 업로드 공통 변수 ******************/
    // Required Variables
    sObjName              = 'KOR_Certificate_Issuerance_History__c' // todo 추후 사용값 변경 필요
    componentTitle        = '엑셀 업로드'; // 추후 필요 시 KOR_Template__c 내 필드로 관리
    componentSubTitle     = '매칭 기부 후원금 업로드 (영수증 자동 발송)'; // 추후 필요 시 KOR_Template__c 내 필드로 관리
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
    mapContactId  = {}; // 후원자번호로 조회된 Contact Record
    mapDonorRegNo = {}; // 후원자 주민등록번호로 조회된 Contact Record
    isShowSpinner = true;

    /******************** 기부금영수증 엑셀 업로드 특화 변수 ******************/
    @api recordId;
    donation = {};
    dataErrorDetail = [];
    excelRowTotalAmount  = 0;
    originDonationAmount = 0;

    // init
    connectedCallback() {
        this.initialisze_JS();
        this.getInitDatas();
    }

    /**************** Initialize Functions ****************/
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

    // Get Pledge Record Date
    @wire(getRecord, {
        recordId: '$recordId',
        fields: [DONATION_AMOUNT, DONATION_CLOSE_DATE, DONATION_IS_STATUTORY]
    })
    setGetRecordCallback({error, data}) {
        if(data) {
            this.donation.amount = getFieldValue(data, DONATION_AMOUNT);
            this.donation.closeDate = getFieldValue(data, DONATION_CLOSE_DATE);
            this.donation.isStatutoryDonation = getFieldValue(data, DONATION_IS_STATUTORY);
            if(!this.donation.isStatutoryDonation) {
                alert(`'법정/지정 여부' 필드 값이 없을 경우 매칭 기부를 업로드 할 수 없습니다.`);
                this.dispatchEvent(new CloseActionScreenEvent());
            }
            console.log('this.donation : ', JSON.stringify(this.donation));
        }
        else {
            console.log('setGetRecordCallback error');
        }
    }


    // 데이터 관련 변수 초기화 (엑셀 파일 변경 시 수행)
    initialize () {
        try {
            this.listExcelData        = [];
            this.mapContactId         = {}; // 후원자번호 기반 Contact Record 맵
            this.mapDonorRegNo        = {}; // 상품명 기반 Product__c Record 맵
            this.currentBatchScope    = -1;
            this.maxChunkSize         = 0;
            this.listExcelDataLength  = 0;
            this.startSlice           = 0;
            this.endSlice             = 0;
            this.uploadStatus         = 'validation';
            this.excelRowTotalAmount  = 0;
            this.originDonationAmount = 0;
            this.dataErrorDetail      = []; 
        }
        catch(e) {
            console.log('initialize() error : ', e.message);
        }
    }

    // 유효 파일 검증을 위한 엑셀 업로드 양식 조회
    getInitDatas () {
        let sObjName = this.sObjName;
        apexGetInitData({sObjName})
        .then(result => {
            console.log('getExcelTemplateInfo result.sampleFileId : ', result.sampleFileId);
            console.log('getExcelTemplateInfo result.listTemplateVariable : ', JSON.stringify(result.listTemplateVariable));
            this.sampleFileId = result.sampleFileId;
            this.listTemplateVariable = result.listTemplateVariable;

            this.listTemplateVariable.forEach(item => {
                this.mapTemplateLabelByApi[item.KOR_Variable_Api__c] = item.KOR_Variable_Label__c;
                this.isShowSpinner = false;
            });
        })
        .catch(error => {});
    }

    /******************* Event Handler ******************/
    // '업로드' 버튼 클릭 시 수행 함수
    handleExcelUploadClick (event) {
        console.log('handleExcelUploadClick access~');
    }
    // '양식 다운로드' 버튼 클릭 시 수행
    handleTemplateFileDownload (event) {
        if(!this.sampleFileId){
            alert('등록된 기부금영수증 엑셀 업로드 양식이 없습니다.');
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


    /**************** Validation Functions ****************/
    retrieveExcelLookupData () {
        let listContactId = new Set([]); // 후원자 번호 List
        let listRegNo = new Set([]); // 주민등록번호 List

        this.listExcelData.forEach(data => {
            if(data.contactId) {
                data.contactId = data.contactId.trim();
                listContactId.add(data.contactId);
            }
            if(data.donorRegNo) {
                data.donorRegNo = data.donorRegNo.trim();
                listRegNo.add(data.donorRegNo);
            }
        });

        let paramMap = {
              'listContactId' : [...listContactId]
            , 'listRegNo' : [...listRegNo]
        };
        
        apexGetLookupRecordMap({paramMap})
        .then(result => {
            this.mapContactId      = result.mapContactId;
            this.mapDonorRegNo     = result.mapDonorRegNo;
            this.mapPicklistOption = result.mapPicklistOption;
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
        
        if(data.donationAmount && !isNaN(data.donationAmount)) {
            this.excelRowTotalAmount += parseInt(data.donationAmount);
            console.log(`------- fnDataFormatValidation amount check : ${this.excelRowTotalAmount} / ${this.donation.amount}`);
        }

    }

    fnRequiredMissingCheck(data) {
        try {
            // '신청자명' 필수 
            if(!data.applicantName) {
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['applicantName']}' 필수`);
            }
            // '후원자ID', '주민등록번호' 항목이 모두 NULL인 경우 INVALID
            if(!data.contactId && !data.donorRegNo) {
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['contactId']}' 혹은 '${this.mapTemplateLabelByApi['donorRegNo']}' 입력 필수`);
            }
            // 발송방법이 '우편'인 경우 
            if(data.requestDM && data.requestDM == 'OK') {
                // 발송방법이 선택되었을 경우, 기부금영수증을 발급하므로 '주민등록번호/사업자번호' 항목 필수
                if(!data.donorRegNo) {
                    data.result = '입력오류';
                    data.resultDetail.push(`'${this.mapTemplateLabelByApi['requestDM']}'일 경우 '${this.mapTemplateLabelByApi['donorRegNo']}' 필수`);
                }
                // 수신자 주소 입력 필수
                if(!data.recipientAddress) {
                    data.result = '입력오류';
                    data.resultDetail.push(`'${this.mapTemplateLabelByApi['requestDM']}'일 경우 '${this.mapTemplateLabelByApi['recipientAddress']}' 필수`);
                }
                // 우편번호 입력 필수
                if(!data.zipCode) {
                    data.result = '입력오류';
                    data.resultDetail.push(`'${this.mapTemplateLabelByApi['requestDM']}'일 경우 '${this.mapTemplateLabelByApi['zipCode']}' 필수`);
                }
            }
            // 발송방법이 '이메일'인 경우
            if(data.requestEmail && data.requestEmail == 'OK') {
                // 발송방법이 선택되었을 경우, 기부금영수증을 발급하므로 '주민등록번호/사업자번호' 항목 필수
                if(!data.donorRegNo) {
                    data.result = '입력오류';
                    data.resultDetail.push(`'${this.mapTemplateLabelByApi['requestEmail']}'일 경우 '${this.mapTemplateLabelByApi['donorRegNo']}' 필수`);
                }
                // 전자메일 입력 필수
                if(!data.email) {
                    data.result = '입력오류';
                    data.resultDetail.push(`'${this.mapTemplateLabelByApi['requestEmail']}'일 경우 '${this.mapTemplateLabelByApi['email']}' 필수`);
                }
            }
            // 발송방법이 '팩스'인 경우 
            if(data.requestFax && data.requestFax == 'OK') {
                // 발송방법이 선택되었을 경우, 기부금영수증을 발급하므로 '주민등록번호/사업자번호' 항목 필수
                if(!data.donorRegNo) {
                    data.result = '입력오류';
                    data.resultDetail.push(`'${this.mapTemplateLabelByApi['requestFax']}'일 경우 '${this.mapTemplateLabelByApi['donorRegNo']}' 필수`);
                }
                // 팩스번호 입력 필수
                if(!data.fax) {
                    data.result = '입력오류';
                    data.resultDetail.push(`'${this.mapTemplateLabelByApi['requestFax']}'일 경우 '${this.mapTemplateLabelByApi['fax']}' 필수`);
                }
            }
            // '납부일자'항목 값이 NULL인 경우 INVALID (원본 Donation의 값 계승)
            if(!data.donationCloseDate) {
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['donationCloseDate']}' 필수`);
            }
            // '후원금액'항목 값이 NULL  혹은 0인 경우 INVALID
            if(!data.donationAmount || data.donationAmount == 0) {
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['donationAmount']}' 필수`);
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
                if(!this.mapContactId[data.contactId]) {
                    data.result = '입력오류';
                    data.resultDetail.push(`존재하지 않는 '${this.mapTemplateLabelByApi['contactId']}'`);
                }
                else {
                    // 조회된 Contact 레코드의 후원자명과 신청자 명이 불일치할 경우 error
                    if(data.applicantName && data.applicantName != this.mapContactId[data.contactId].Name) {
                        data.result = '입력오류';
                        data.resultDetail.push(`후원자 정보 불일치('${this.mapTemplateLabelByApi['applicantName']}')`);
                    }
                    // 엑셀 내 주민등록번호/사업자등록번호 항목이 입력되었으나 조회된 후원자에 해당 필드값이 없을 경우 error
                    if(data.donorRegNo) {
                        if(!this.mapContactId[data.contactId].KOR_Resident_Registration_Number__c || (data.donorRegNo != this.mapContactId[data.contactId].KOR_Resident_Registration_Number__c)) {
                            data.result = '입력오류';
                            data.resultDetail.push(`후원자 정보 불일치('${this.mapTemplateLabelByApi['donorRegNo']}')`);
                        } 
                    }
                }
            }
            // 후원자ID가 입력되지 않았고, '이름 + 주민등록번호/사업자등록번호' 조합으로 조회되는 Contact Record가 2개 이상인 경우
            else if(data.applicantName && data.donorRegNo) {
                let donorKey = `${data.applicantName}_${data.donorRegNo}`;
                // 해당 조합으로 조회된 후원자 레코드가 2개 이상인 경우
                if(this.mapDonorRegNo[donorKey] && this.mapDonorRegNo[donorKey].length > 1) {
                    data.result = '입력오류';
                    data.resultDetail.push(`중복된 후원자 정보가 존재합니다.`);
                }
            }
        }
        catch(e) {
            console.log('fnLookupDataExistCheck error : ', e.message);
        }
    }
    
    fnDataFormatValidation (data) {
        try {
            // this.fnOptionValidation(data);
            // 발송 방법이 우편이면서 '우편' 항목에 입력된 값이 'OK'가 아닌 경우
            if(data.requestDM && data.requestDM != 'OK') {
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['requestDM']}' 항목 내 'OK' 외 입력 불가`);
            }
            // 발송 방법이 이메일이면서 '이메일' 항목에 입력된 값이 'OK'가 아닌 경우
            if(data.requestEmail && data.requestEmail != 'OK') {
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['requestEmail']}' 항목 내 'OK' 외 입력 불가`);
            }
            // 발송 방법이 팩스면서 '팩스' 항목에 입력된 값이 'OK'가 아닌 경우
            if(data.requestFax && data.requestFax != 'OK') {
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['requestFax']}' 항목 내 'OK' 외 입력 불가`);
            }
            // '이메일' 형식 오류 시
            if(data.email && !new RegExp(/^[0-9a-zA-Z]([-_.]?[0-9a-zA-Z]?)*@[0-9a-zA-Z]([-_.]?[0-9a-zA-Z]?)*\.[a-zA-Z]([\.]?[a-zA-Z]?)*$/).test(data.email)){
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['email']}' 형식 오류`);
            }
            // '팩스번호' 형식 오류 시
            if(data.fax && (!new RegExp(/^[0-9]{9}$/).test(data.fax) // {000000000} 
                            && !new RegExp(/^[0-9]{10}$/).test(data.fax) // {0000000000}
                            && !new RegExp(/^[0-9]{11}$/).test(data.fax) // {00000000000}
                            && !new RegExp(/^[0-9]{2}[-]+[0-9]{3}[-]+[0-9]{4}$/).test(data.fax) // {00-000-0000}
                            && !new RegExp(/^[0-9]{2}[-]+[0-9]{4}[-]+[0-9]{4}$/).test(data.fax) // {00-0000-0000}
                            && !new RegExp(/^[0-9]{3}[-]+[0-9]{3}[-]+[0-9]{4}$/).test(data.fax) // {000-000-0000}
                            && !new RegExp(/^[0-9]{3}[-]+[0-9]{4}[-]+[0-9]{4}$/).test(data.fax))) {// {000-0000-0000}
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['fax']}' 형식 오류`);
            }
            // '납부일자' 형식 오류 시
            if(data.donationCloseDate && !new RegExp(/^((18|19|20)\d\d)?([-/.])?(\s)*([1-9]|0[1-9]|1[012])([-/.])?(\s)*([1-9]|0[1-9]|[12][0-9]|3[01])$/).test(data.donationCloseDate)){
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['donationCloseDate']}' 형식 오류 (YYYY-MM-DD 입력 요망)`);
            }
            // '주민등록번호/사업자등록번호' 형식 오류 시
            if(data.donorRegNo && (!new RegExp(/^[0-9]{6}[-]+[0-9]{7}$/).test(data.donorRegNo) && !new RegExp(/^[0-9]{3}[-]+[0-9]{2}[-]+[0-9]{5}$/).test(data.donorRegNo))) {
                data.result = '입력오류';
                data.resultDetail.push(`'${this.mapTemplateLabelByApi['donorRegNo']}' 형식 오류 ('-' 포함 전체 입력 요망)`);
            }
            // '후원금액'값이 숫자가 아닐 경우 
            if(data.donationAmount) {
                if(isNaN(data.donationAmount)) {
                    data.result = '입력오류';
                    data.resultDetail.push(`'${this.mapTemplateLabelByApi['donationAmount']}' 형식 오류 (숫자 입력 요망)`);
                }
                else if(this.excelRowTotalAmount > this.donation.amount) {
                    data.result = '입력오류';
                    data.resultDetail.push(`등록 가능한 후원총액(${ new Intl.NumberFormat("ko-KR", {}).format(this.donation.amount,)}원)을 초과`);
                }
            }
            // '우편번호'값이 숫자가 아닐 경우 
            if(data.zipCode && !new RegExp(/^[0-9]{5}$/).test(data.donorRegNo)) {
                if(isNaN(data.zipCode)) {
                    data.result = '입력오류';
                    data.resultDetail.push(`'${this.mapTemplateLabelByApi['zipCode']}' 형식 오류 (5자리 숫자 입력 요망)`);
                }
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

            // '후원자번호'를 통한 후원자 Record 매칭 (By Contact.sescore__Supporter_Id__c)
            if(data.contactId) {
                data.contactRecordId = this.mapContactId[data.contactId].Id;
            }
            // '주민등록번호 + 이름'을 통한 후원자 Record 매칭
            if (data.applicantName && data.donorRegNo) {
                let donorKey = `${data.applicantName}_${data.donorRegNo}`;
                if(this.mapDonorRegNo[donorKey] && this.mapDonorRegNo[donorKey].length == 1) {
                    data.contactRecordId = this.mapDonorRegNo[donorKey][0].Id;
                }
            }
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
    
    isValidateExcelFile (excelSheet) {
        let isValid = true;
        try {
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
        }
        catch (e) {
            console.log('isValidateExcelFile error : ', e.message);
            return false;
        }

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
                alert('기부금 영수증 발급 신청 업로드가 완료되었습니다');
                this.updateOriginDonation(); // 원본 무기명 기업 후원금을 변경한다.
                return false;
            }
            this.handleSaveCertificate();
        }
        catch(e) {
            console.log('saveBatchChunking error : ', e.message);
        }
    }

    updateOriginDonation() {
        const param = {
              'donationId'   : this.recordId
            , 'originAmount' : (this.donation.amount - this.excelRowTotalAmount)
        };
        apexUpdateOriginDonation(param)
        .then(result => {
            notifyRecordUpdateAvailable([{'recordId': this.recordId}]);
            alert('원본 후원금이 업데이트 되었습니다. 프로세스를 종료합니다.');
            this.uploadStatus  = 'complete';
            this.isShowSpinner = false;
        });
    }
    

    handleSaveCertificate() {
        console.log('handleSaveCertificate access ');
        try {

            let listInsertExcelDatas = [];
            listInsertExcelDatas = this.listExcelData.filter(target => (target.result == '대기' && target.idx > this.startSlice && target.idx <= this.endSlice));

            if(listInsertExcelDatas && listInsertExcelDatas.length > 0) {
                this.saveMatchingGiftList(listInsertExcelDatas);
            }
            else {
                this.saveBatchChunking();
            }
        } catch (e) {
            console.log('handleSaveCertificate error : ', e.message);
        }
    }

    saveMatchingGiftList(listExcelDatas) {
        const donationId = this.recordId;

        apexSaveMatchingGiftList({donationId, listExcelDatas})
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
                console.log('apexsaveMatchingGiftList error : ', e.message);
            }
        })
        .catch(errors => {
            alert('saveMatchingGiftList error!')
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
                return '기부금영수증 발급 요청 유효성 검사 진행 중입니다. 잠시만 기다려주세요.';
            case 'insertBatch' : 
                return `기부금영수증 발급 요청 업로드 진행 중입니다. 잠시만 기다려 주세요. (진행률 : ${this.endSlice}/${this.listExcelDataLength})`;
            case 'complete' :
                if(failedDataLength == 0) {
                    return `업로드가 완료되었습니다. 전체 ${this.listExcelDataLength} 건의 증명서 발급요청이 생성되었습니다.`;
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