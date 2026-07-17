global class KOR_CIH_TriggerHandler extends npsp.TDTM_RunnableMutable {

    private List<KOR_Certificate_Issuerance_History__c> listNew {get;set;}
    private List<KOR_Certificate_Issuerance_History__c> listOld {get;set;}
    private Map<Id, KOR_Certificate_Issuerance_History__c> mapOld {get;set;}

    global override void run(List<SObject> listNew, List<SObject> listOld, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {
        // 변수 초기화
        this.listNew = (List<KOR_Certificate_Issuerance_History__c>) listNew;
        this.listOld = (List<KOR_Certificate_Issuerance_History__c>) listOld;
        
        if(listOld != null) {
            this.mapOld  = new Map<Id, KOR_Certificate_Issuerance_History__c>();
            this.mapOld.putAll(this.listOld);
        }

        // BEFORE INSERT Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterInsert) {
            // 필요 시 관련 로직 기재
            doCertificateHandle();
        }
        // BEFORE INSERT Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterUpdate) {
            // 필요 시 관련 로직 기재
            doCertificateHandle();
            doCertificateSendRequest();
        }
    }

    private void doCertificateHandle () {
        system.debug('line 23'); 
        List<KOR_Certificate_Issuerance_History__c> targets = new List<KOR_Certificate_Issuerance_History__c>(); // 기부금 영수증
        
        Set<Id> setDeleteDetailCertiIds = new Set<Id>();

        for(KOR_Certificate_Issuerance_History__c newCertiIssueHistory : listNew) {
            // 기부금 영수증 신규 생성인 경우
            if(mapOld == null && newCertiIssueHistory.KOR_Certificate_Type__c == 'PA') {
                system.debug('신규생성~');
                targets.add(newCertiIssueHistory);
            }
            // 업데이트인 경우
            else if(mapOld != null) {
                system.debug('기부금영수증 내 변경 건');
                // 다른 증명서 유형에서 '기부금 영수증'으로 변경된 경우
                if(newCertiIssueHistory.KOR_Certificate_Type__c == 'PA' && mapOld.get(newCertiIssueHistory.Id).KOR_Certificate_Type__c != 'PA') {
                    system.debug('다른 증명서 유형에서 "기부금 영수증"으로 변경된 경우');
                    targets.add(newCertiIssueHistory);
                }
                // '기부금 영수증'에서 다른 증명서 유형으로 변경된 경우
                else if(newCertiIssueHistory.KOR_Certificate_Type__c != 'PA' && mapOld.get(newCertiIssueHistory.Id).KOR_Certificate_Type__c == 'PA') {
                    system.debug('"기부금 영수증"에서 다른 증명서 유형으로 변경된 경우');
                    setDeleteDetailCertiIds.add(newCertiIssueHistory.Id);
                }
                else if(newCertiIssueHistory.KOR_Certificate_Type__c == 'PA' && mapOld.get(newCertiIssueHistory.Id).KOR_Certificate_Type__c == 'PA') {
                    system.debug('기부금 영수증 내 필드가 변경된 경우 before : ' + mapOld.get(newCertiIssueHistory.Id).KOR_Certificate_Type__c + ' / after : ' + newCertiIssueHistory.KOR_Request_Interval__c);
                    // [수정] 요청 범위 변경
                    if((newCertiIssueHistory.KOR_Request_Interval__c == 'Gift' && mapOld.get(newCertiIssueHistory.Id).KOR_Request_Interval__c != 'Gift') || (newCertiIssueHistory.KOR_Request_Interval__c != 'Gift' && mapOld.get(newCertiIssueHistory.Id).KOR_Request_Interval__c == 'Gift')) { // Month, Year, Day에서 Gift로 요청 범위가 변경되었을 경우
                        system.debug('"기부금 영수증"의 요청범위가 변경된 경우');
                        setDeleteDetailCertiIds.add(newCertiIssueHistory.Id);
                        targets.add(newCertiIssueHistory);
                    }
                    // [수정] 시작일 변경
                    else if(newCertiIssueHistory.KOR_Start_Date__c != mapOld.get(newCertiIssueHistory.Id).KOR_Start_Date__c) {
                        system.debug('"기부금 영수증"의 시작일이 변경된 경우');
                        setDeleteDetailCertiIds.add(newCertiIssueHistory.Id);
                        targets.add(newCertiIssueHistory);
                    }
                    // [수정] 종료일 변경
                    else if(newCertiIssueHistory.KOR_End_Date__c != mapOld.get(newCertiIssueHistory.Id).KOR_End_Date__c) {
                        system.debug('"기부금 영수증"의 종료일이 변경된 경우');
                        setDeleteDetailCertiIds.add(newCertiIssueHistory.Id);
                        targets.add(newCertiIssueHistory);
                    }
                }
            }
        }
            
        system.debug('setDeleteDetailCertiIds : ' + setDeleteDetailCertiIds);
        system.debug('targets(' + targets.size() + ') : ' + targets);
        if(!setDeleteDetailCertiIds.isEmpty()) {
            deleteCertificateDetail(setDeleteDetailCertiIds);
        }
        // 기부금 영수증
        if(!targets.isEmpty()) {
            createCertificateDetail(targets);
        }
    }

    private void deleteCertificateDetail(Set<Id> setDeleteDetailCertiIds) {
        List<KOR_Certificate_Detail__c> listDeleteDetails = [
                SELECT Id
                FROM   KOR_Certificate_Detail__c
                WHERE  KOR_Certificate_Issuerance_History__c IN :setDeleteDetailCertiIds
        ];

        if(!listDeleteDetails.isEmpty()){
            delete listDeleteDetails;
        }
    }

    // 기부금 영수증일 경우 
    private void createCertificateDetail(List<KOR_Certificate_Issuerance_History__c> targets_PA) {
        Set<Id> setContactIds = new Set<Id>(); 
        // 기부금 시작일 & 종료일 MAX/MIN 값 잡기 위함 
        Date minStartDate  = null;
        Date tempStartDate = null;
        Date maxEndDate    = null;
        Date tempEndDate   = null;

        List<KOR_Certificate_Detail__c> listCertificateDetailInsert =  new List<KOR_Certificate_Detail__c>();
        KOR_Certificate_Detail__c  newCertificateDetail = new KOR_Certificate_Detail__c();

        Map<Id, KOR_Certificate_Issuerance_History__c> mapDonationCertiRequest = new Map<Id, KOR_Certificate_Issuerance_History__c>();
        Set<Id> setGiftIds = new Set<Id>();

        for(KOR_Certificate_Issuerance_History__c newCertiIssueHistory : targets_PA) {
            if(newCertiIssueHistory.KOR_Request_Interval__c == 'Gift' && newCertiIssueHistory.KOR_Donation__c != null) {
                setGiftIds.add(newCertiIssueHistory.KOR_Donation__c );
            }
        }

        Map<Id, Opportunity> mapDonation = new Map<Id, Opportunity>();
        mapDonation.putAll([
                SELECT Id, Amount, KOR_Is_Statutory_Donation__c
                FROM   Opportunity
                WHERE  Id =: setGiftIds
        ]);
        
        for(KOR_Certificate_Issuerance_History__c newCertiIssueHistory : targets_PA) {
            // 요청 구분이 'Gift'일 경우 insert 별도 처리한다.
            if(newCertiIssueHistory.KOR_Request_Interval__c == 'Gift' && newCertiIssueHistory.KOR_Donation__c != null) {
                newCertificateDetail = new KOR_Certificate_Detail__c();
                newCertificateDetail.KOR_Contact__c  = newCertiIssueHistory.KOR_Contact__c;
                newCertificateDetail.KOR_Donation__c = newCertiIssueHistory.KOR_Donation__c;
                newCertificateDetail.KOR_Certificate_Issuerance_History__c = newCertiIssueHistory.Id;
                
                if(mapDonation.get(newCertiIssueHistory.KOR_Donation__c) != null) {
                    newCertificateDetail.KOR_Amount__c = mapDonation.get(newCertiIssueHistory.KOR_Donation__c).Amount;
                    newCertificateDetail.KOR_Is_Statutory_Donation__c = mapDonation.get(newCertiIssueHistory.KOR_Donation__c).KOR_Is_Statutory_Donation__c;
                }
                listCertificateDetailInsert.add(newCertificateDetail);
                mapDonationCertiRequest.put(newCertiIssueHistory.Id, newCertiIssueHistory);
                continue;
            }

            if(minStartDate == null && maxEndDate == null) {
                minStartDate  = newCertiIssueHistory.KOR_Start_Date__c;
                maxEndDate    = newCertiIssueHistory.KOR_End_Date__c;
            }

            if(minStartDate > newCertiIssueHistory.KOR_Start_Date__c) {
                minStartDate = newCertiIssueHistory.KOR_Start_Date__c;
            }
            
            if(maxEndDate < newCertiIssueHistory.KOR_End_Date__c) {
                maxEndDate = newCertiIssueHistory.KOR_End_Date__c;
            }
            setContactIds.add(newCertiIssueHistory.KOR_Contact__c);
        }

            
        Map<Id, List<Opportunity>> mapDonationByContactId = new Map<Id, List<Opportunity>>();
        List<Opportunity> valueList = new List<Opportunity>();

        for(Opportunity donation : KOR_UTIL_Certificate.getCertificateRelatedDonation(setContactIds, minStartDate, maxEndDate)) {
            valueList = mapDonationByContactId.get(donation.npsp__Primary_Contact__c);
            
            if(valueList == null) {
                valueList = new List<Opportunity>();
            }
            valueList.add(donation);
            mapDonationByContactId.put(donation.npsp__Primary_Contact__c, valueList);
        }

        for(KOR_Certificate_Issuerance_History__c newCertiIssueHistory : targets_PA){
            valueList = mapDonationByContactId.get(newCertiIssueHistory.KOR_Contact__c);
            if((valueList == null || valueList.isEmpty()) && mapDonationCertiRequest.get(newCertiIssueHistory.Id) == null) {
                newCertiIssueHistory.addError('기부금 영수증 생성 가능한 후원금이 없습니다.');
                continue;
            }
            
            if(mapDonationByContactId.get(newCertiIssueHistory.KOR_Contact__c) != null)  {
                for(Opportunity donation : mapDonationByContactId.get(newCertiIssueHistory.KOR_Contact__c)) {
                    if(donation.KOR_Gift_Date__c >= newCertiIssueHistory.KOR_Start_Date__c && donation.KOR_Gift_Date__c <= newCertiIssueHistory.KOR_End_Date__c){
                        newCertificateDetail = new KOR_Certificate_Detail__c();
                        newCertificateDetail.KOR_Certificate_Issuerance_History__c = newCertiIssueHistory.Id;
                        newCertificateDetail.KOR_Contact__c  = newCertiIssueHistory.KOR_Contact__c;
                        newCertificateDetail.KOR_Donation__c = donation.Id;
                        newCertificateDetail.KOR_Amount__c   = donation.Amount;
                        newCertificateDetail.KOR_Is_Statutory_Donation__c = donation.KOR_Is_Statutory_Donation__c;
                        listCertificateDetailInsert.add(newCertificateDetail);
                    }
                }
            }
        }
        if(!listCertificateDetailInsert.isEmpty()) {
            insert listCertificateDetailInsert;
        }
    }

    private void doCertificateSendRequest() {
        Set<Id> setSendRequestIds = new Set<Id>();
        
        for(KOR_Certificate_Issuerance_History__c newCertificate : listNew) {
            
            if(mapOld == null) {
                continue;
            }
            // 우편발송 요청
            if(newCertificate.KOR_Request_DM__c && String.isNotBlank(mapOld.get(newCertificate.Id).KOR_DM_Status__c) && mapOld.get(newCertificate.Id).KOR_DM_Status__c == 'Waiting' && newCertificate.KOR_DM_Status__c == 'InProgress' ) {
                setSendRequestIds.add(newCertificate.Id);
            }
            // 빠른우편 발송 요청
            else if(newCertificate.KOR_Request_Fast_DM__c && String.isNotBlank(mapOld.get(newCertificate.Id).KOR_Fast_DM_Status__c) && mapOld.get(newCertificate.Id).KOR_Fast_DM_Status__c == 'Waiting' && newCertificate.KOR_Fast_DM_Status__c == 'InProgress' ) {
                setSendRequestIds.add(newCertificate.Id);
            }
            // 이메일 발송 요청
            else if(newCertificate.KOR_Request_Email__c && String.isNotBlank(mapOld.get(newCertificate.Id).KOR_Email_Status__c) && mapOld.get(newCertificate.Id).KOR_Email_Status__c == 'Waiting' && newCertificate.KOR_Email_Status__c == 'InProgress' ) {
                setSendRequestIds.add(newCertificate.Id);
            }
            // 팩스 발송 요청
            else if(newCertificate.KOR_Request_Fax__c && String.isNotBlank(mapOld.get(newCertificate.Id).KOR_Fax_Status__c) && mapOld.get(newCertificate.Id).KOR_Fax_Status__c == 'Waiting' && newCertificate.KOR_Fax_Status__c == 'InProgress' ) {
                setSendRequestIds.add(newCertificate.Id);
            }
            
            system.debug('KOR_Request_Email__c : ' + newCertificate.KOR_Request_Email__c);
            system.debug('old KOR_Email_Status__c : ' + mapOld.get(newCertificate.Id).KOR_Email_Status__c);
            system.debug('new KOR_Email_Status__c : ' + newCertificate.KOR_Email_Status__c);
            
        }
        system.debug('setSendRequestIds : ' + setSendRequestIds);

        if(!setSendRequestIds.isEmpty()) {
            KOR_CIH_SendRequestBatch sendRequestBatch = new KOR_CIH_SendRequestBatch(setSendRequestIds);
            Database.executeBatch(sendRequestBatch, 1);
        }
    }
}