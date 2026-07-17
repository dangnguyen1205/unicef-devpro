public without sharing class KOR_CertificatePDFController {
    
    /****************************************************************/
    /********************** Lightning Compnent **********************/
    /****************************************************************/
    @AuraEnabled
    public static KOR_Certificate_Issuerance_History__c setCertificateInitData(Id recordId) {
        system.debug('setCertificateInitData access');
    
        KOR_Certificate_Issuerance_History__c currentCertificate = [
            SELECT   Id
                   , KOR_Request_DM__c
                   , KOR_DM_Status__c
                   , KOR_Issuerance_Number__c
                   , KOR_Certificate_File_Url__c
            FROM   KOR_Certificate_Issuerance_History__c
            WHERE  Id =: recordId
        ][0];

        if(String.isBlank(currentCertificate.KOR_Issuerance_Number__c) && (currentCertificate.KOR_Request_DM__c && String.isNotBlank(currentCertificate.KOR_DM_Status__c) && currentCertificate.KOR_DM_Status__c == 'Waiting') || (currentCertificate.KOR_Request_Fast_DM__c && String.isNotBlank(currentCertificate.KOR_Fast_DM_Status__c) && currentCertificate.KOR_Fast_DM_Status__c == 'Waiting')) {
            currentCertificate.KOR_DM_Status__c = 'InProgress';
            update currentCertificate;
        }

        return getCertificateInitData(recordId);
    }

    @AuraEnabled
    public static KOR_Certificate_Issuerance_History__c getCertificateInitData(Id recordId) {
        // file이 생성되어 있으면 해당 파일 주소 띄우기
        return [SELECT KOR_Certificate_Type__c, KOR_Certificate_File_Url__c FROM KOR_Certificate_Issuerance_History__c WHERE Id =: recordId][0];
    }
    /****************************************************************/
    /******************** Visualforce Page (PDF) ********************/
    /****************************************************************/
    public KOR_CertificatePDFController(ApexPages.StandardSetController controller) {
        listCertificatePA   = new List<KOR_Util_Certificate.WrapperPA>();
        listCertificateCM   = new List<KOR_Util_Certificate.WrapperCM>();
        mapCertificatePAIds = new Map<Id, List<KOR_UTIL_Certificate.WrapperPA>>();
        listCertificateIds  = new List<Id>();
        certificateId       = null;
        renderType          = null;
        certiType           = null;
        viewMode            = null;
        ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'Could not find record'));
    }      

    public void getCertificateViewData() {
        system.debug('getCertificateViewData access');
        // 기본 변수 세팅
        setViewVariable();
        // 문서 타입 별 데이터 조회 분기 처리
        switch on certiType {
            when 'PA' { // 기부금영수증(PA) 조회
                mapCertificatePAIds = KOR_UTIL_Certificate.getCertificatePAList(listCertificateIds);
            }
            when 'PF' { // 후원금납입영수증(PF) 출력 데이터 목록 조회
                listCertificateCM  = KOR_UTIL_Certificate.getCertificateList(certificateId, 'PF');
            }
            when 'EF' { // 후원금납입영수증 영문(EF) 출력 데이터 목록 조회
                listCertificateCM = KOR_UTIL_Certificate.getCertificateList(certificateId, 'EF');
            }
            when 'PB' { // 개인 후원확인서 (PB) 출력 데이터 변수
                listCertificateCM = KOR_UTIL_Certificate.getCertificateList(certificateId, 'PB');
            }
            when 'PC' { // 기업 후원확인서 (PC) 출력 데이터 변수 
                listCertificateCM = KOR_UTIL_Certificate.getCertificateList(certificateId, 'PC');
                system.debug('listCertificateCM : ' + listCertificateCM.size());
            }
            when 'EA' { // 영문영수증 (EA) 출력 데이터 변수
                listCertificateCM = KOR_UTIL_Certificate.getCertificateList(certificateId, 'EA');
            }
            when 'EB' { // 영문증명서-개인 (EB) 출력 데이터 변수
                listCertificateCM = KOR_UTIL_Certificate.getCertificateList(certificateId, 'EB');
            }
            when 'EC' { // 영문증명서-기업 (EC) 출력 데이터 변수
                listCertificateCM = KOR_UTIL_Certificate.getCertificateList(certificateId, 'EC');
            }
            when 'PH' { // 기부금납입확인서 (PH) 출력 데이터 변수
                listCertificateCM = KOR_UTIL_Certificate.getCertificateList(certificateId, 'PH');
            }
            when 'PG' { // 감사장 (PG) 출력 데이터 변수
                listCertificateCM = KOR_UTIL_Certificate.getCertificateList(certificateId, 'PG');
            }
            when 'EG' { // 감사장 (EG) 출력 데이터 변수
                listCertificateCM = KOR_UTIL_Certificate.getCertificateList(certificateId, 'EG');
            }
        }
    }

    private void setViewVariable() {
        viewMode      = ApexPages.currentPage().GetParameters().get('viewMode');
        certiType     = ApexPages.currentPage().GetParameters().get('certiType');
        certificateId = ApexPages.currentPage().GetParameters().get('certificateId');
        renderType    = (String.isNotBlank(viewMode) && viewMode == 'print') ? '' : 'pdf';
        renderFontClass = (String.isNotBlank(renderType) && renderType == 'pdf') ? 'font_pdf' : 'font_print';
        system.debug('viewMode        : ' + viewMode);
        system.debug('certiType       : ' + certiType);
        system.debug('certificateId   : ' + certificateId);
        system.debug('renderType      : ' + renderType);
        system.debug('renderFontClass : ' + renderFontClass);

        listCertificateIds =  new List<Id>{certificateId};
    }

    // [공통] 증명서 발급 요청 Record Id
    public Id certificateId  {get; set;}
    public List<Id> listCertificateIds {get;set;}

    // 기부금영수증 (PA) 출력 데이터 변수
    public List<KOR_UTIL_Certificate.WrapperPA> listCertificatePA {get;set;}
    public Map<Id, List<KOR_UTIL_Certificate.WrapperPA>> mapCertificatePAIds {get;set;}

    // 그 외 증명서 공통
    public List<KOR_UTIL_Certificate.WrapperCM> listCertificateCM {get;set;}  

    // 화면 제어 관련
    public String viewMode   {get;set;}
    public String certiType  {get;set;}
    public String renderType {get;set;}
    public String renderFontClass {get;set;}
    
    
}