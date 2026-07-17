public with sharing class KOR_CIH_SendRequestBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {
    private Set<Id> setTargetIds;
    private Map<Id, Id> mapCertificateFileIds;
    private String baseUrl;
    // https://unicefkr--devpro.sandbox.my.salesforce.com/services/data/v63.0/sobjects/ContentVersion/068JO0000010J25YAE/VersionData

    // 다중 발송 방법일 경우 처리 필요함 - 동일 파일로 발송 핸들링되어야 하기 때문에
    // 아니 이메일 배치일 필요가 없지...파일만 생성해주는 거니까 > 파일 생성 배치로 변경
    public KOR_CIH_SendRequestBatch(Set<Id> setTargetIds) {
        this.setTargetIds = new Set<Id>();
        this.mapCertificateFileIds = new Map<Id, Id>();

        // 일단 이메일 먼저
        this.baseUrl = URL.getOrgDomainURL().toExternalForm();
        this.setTargetIds = setTargetIds;
        for(Id idKey : this.setTargetIds) {
            mapCertificateFileIds.put(idKey, null);
        }
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {        
        return Database.getQueryLocator([
                SELECT  Id
                      , KOR_Certificate_Type__c
                      , KOR_Issuerance_Number__c // Id
                      , KOR_Certificate_File_Url__c
                      , KOR_Request_Email__c
                      , KOR_Fax__c
                FROM    KOR_Certificate_Issuerance_History__c
                WHERE   Id IN :setTargetIds
        ]);
    }
    
    public void execute(Database.BatchableContext BC, List<KOR_Certificate_Issuerance_History__c> scope){
        // Visualforce Page PDF Rendering
        KOR_Certificate_Issuerance_History__c sendTargetCertificate = scope[0];

        if(String.isBlank(sendTargetCertificate.KOR_Certificate_File_Url__c)) {
            

            PageReference certificatePage = new PageReference('/apex/KOR_CertificateView_' + sendTargetCertificate.KOR_Certificate_Type__c);

            certificatePage.getParameters().put('viewMode', 'pdf');
            certificatePage.getParameters().put('renderType', 'pdf');
            certificatePage.getParameters().put('certificateId', sendTargetCertificate.Id);
            certificatePage.getParameters().put('certiType', sendTargetCertificate.KOR_Certificate_Type__c);

            Blob certificatePDF = certificatePage.getContentAsPDF();
            ContentVersion certificateFile = new ContentVersion();
            certificateFile.Title = sendTargetCertificate.Id + '.pdf';
            certificateFile.VersionData = certificatePDF;
            certificateFile.PathOnClient = certificateFile.Title;
            insert certificateFile;

            certificateFile = [SELECT Id, Title, ContentDocumentId FROM ContentVersion WHERE Id =: certificateFile.Id][0];

            ContentDocumentLink objContentDocumentLink = new ContentDocumentLink();
            objContentDocumentLink.ContentDocumentId = certificateFile.ContentDocumentId;        
            objContentDocumentLink.LinkedEntityId = sendTargetCertificate.Id;      
            insert objContentDocumentLink;   

            sendTargetCertificate.KOR_Certificate_File_Url__c = baseUrl + '/services/data/v63.0/sobjects/ContentVersion/' + certificateFile.Id + '/VersionData';
            update sendTargetCertificate;
            
        }
    }

    // 발송방법 별 Send History 생성
    public void finish(Database.BatchableContext BC){
        // Send History 생성
        // 이후 Send History 트리거에서 실제 발송 진행
        List<KOR_Send_History__c> listInsertSendHistory = new List<KOR_Send_History__c>();
        KOR_Send_History__c newSendHistory;
        
        KOR_Template__c emailTemplate = [SELECT Id FROM KOR_Template__c WHERE KOR_Template_Code__c = 'Certificate_Email_Send'][0];

        Map<Id, KOR_Certificate_Issuerance_History__c> mapSendTargetCertificate = new Map<Id, KOR_Certificate_Issuerance_History__c>();
        mapSendTargetCertificate.putAll([
                SELECT Id
                     , KOR_Contact__c
                     , KOR_Request_Fax__c
                     , KOR_Fax_Status__c
                     , KOR_Request_Email__c
                     , KOR_Email_Status__c
                     , KOR_Request_DM__c
                     , KOR_DM_Status__c
                     , KOR_Request_Fast_DM__c
                     , KOR_Fast_DM_Status__c
                     , KOR_Email__c
                     , KOR_Fax__c
                FROM   KOR_Certificate_Issuerance_History__c
                WHERE  Id IN: setTargetIds
                AND    KOR_Certificate_File_Url__c != null
                AND    (
                       (KOR_Request_Fax__c   = true AND KOR_Fax_Status__c   = 'InProgress')
                    OR (KOR_Request_Email__c = true AND KOR_Email_Status__c = 'InProgress')
                    OR (KOR_Request_Fax__c   = true AND KOR_Fax_Status__c   = 'InProgress')
                    OR (
                            (KOR_Request_DM__c   = true AND KOR_DM_Status__c    = 'InProgress') 
                        or (KOR_Request_Fast_DM__c  = true AND KOR_Fast_DM_Status__c = 'InProgress')
                    )
                )
        ]);
        
        for(KOR_Certificate_Issuerance_History__c certificateIssuerance : mapSendTargetCertificate.values()) {

            // 팩스 발송인 경우 처리
            if(certificateIssuerance.KOR_Request_Fax__c && certificateIssuerance.KOR_Fax_Status__c == 'InProgress') {
                newSendHistory = new KOR_Send_History__c(); 
                newSendHistory.KOR_Send_Channel__c = 'Fax';
                newSendHistory.KOR_Contact__c = certificateIssuerance.KOR_Contact__c;
                newSendHistory.KOR_Certificate_Issuerance_History__c = certificateIssuerance.Id;
                listInsertSendHistory.add(newSendHistory);
            }
            // 이메일 발송인 경우 처리
            if(certificateIssuerance.KOR_Request_Email__c && certificateIssuerance.KOR_Email_Status__c == 'InProgress') {
                newSendHistory = new KOR_Send_History__c(); 
                newSendHistory.KOR_Send_Channel__c = 'Email';
                newSendHistory.KOR_Email__c = certificateIssuerance.KOR_Email__c;
                newSendHistory.KOR_Contact__c = certificateIssuerance.KOR_Contact__c;
                newSendHistory.KOR_Certificate_Issuerance_History__c = certificateIssuerance.Id;
                newSendHistory.KOR_Template__c = emailTemplate.Id;
                listInsertSendHistory.add(newSendHistory);
            }
            // 일반우편 or 빠른우편 발송인 경우 처리
            if((certificateIssuerance.KOR_Request_DM__c && certificateIssuerance.KOR_DM_Status__c == 'InProgress') || (certificateIssuerance.KOR_Request_Fast_DM__c && certificateIssuerance.KOR_Fast_DM_Status__c == 'InProgress')) {
                newSendHistory = new KOR_Send_History__c(); 
                newSendHistory.KOR_Send_Channel__c = 'DM';
                newSendHistory.KOR_Fax__c = certificateIssuerance.KOR_Fax__c;
                newSendHistory.KOR_Contact__c = certificateIssuerance.KOR_Contact__c;
                newSendHistory.KOR_Certificate_Issuerance_History__c = certificateIssuerance.Id;
                listInsertSendHistory.add(newSendHistory);
            }
        }
        system.debug('listInsertSendHistory : ' + listInsertSendHistory);
        if(!listInsertSendHistory.isEmpty()) {
            insert listInsertSendHistory;
        }
    }
    
}