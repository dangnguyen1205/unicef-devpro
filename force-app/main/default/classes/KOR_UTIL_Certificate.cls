public without sharing class KOR_UTIL_Certificate {

    private static final Integer MAX_ROW_LENGTH_BY_PAGE = 12;
    /****************************************************/
    /******************* Query Method *******************/
    /****************************************************/
    // 대상 증명서발급요청(KOR_Certificate_Issuerance_History__c/Master)의 연관 증명서상세(KOR_Certificate_Detail__c)를 조회한다. 
    public static List<KOR_Certificate_Detail__c> getAllCertificateDetail(List<Id> listTargetIds) {
        return [
                SELECT KOR_Donation__r.Amount 
                     , KOR_Donation__r.KOR_Gift_Date__c
                     , KOR_Donation__r.KOR_Issuerance_Number__c
                     , KOR_Donation__r.KOR_Is_Statutory_Donation__c
                     , KOR_Certificate_Issuerance_History__c
                     , KOR_Certificate_Issuerance_History__r.KOR_Request_Interval__c
                     , KOR_Certificate_Issuerance_History__r.KOR_Issuerance_Number__c
                     , KOR_Is_Statutory_Donation__c
                FROM   KOR_Certificate_Detail__c
                WHERE  KOR_Certificate_Issuerance_History__c IN :listTargetIds
                ORDER BY KOR_Certificate_Issuerance_History__c, KOR_Donation__r.KOR_Gift_Date__c, KOR_Donation__r.KOR_Is_Statutory_Donation__c
        ];
    }
    

    // 대상 증명서발급요청(KOR_Certificate_Issuerance_History__c) 목록을 조회한다. 
    public static List<KOR_Certificate_Issuerance_History__c> getCertificateIssueranceHistory(List<Id> listTargetIds) {
        return [
                SELECT Id
                    // 증명서 정보
                     , KOR_Memo__c
                     , KOR_Issuerance_Number__c
                     , KOR_Serial_Number__c
                     , KOR_Issuerance_DT__c
                     , KOR_Donation__c
                     , KOR_Request_Interval__c
                     , KOR_Start_Date__c
                     , KOR_End_Date__c
                     , KOR_Certificate_Type__c
                     , KOR_ru_Total_Amount__c
                     , KOR_English_Name__c
                     , KOR_Fundraising_Activity__c
                     , KOR_Donation_History__c
                     , KOR_Donation__r.KOR_Gift_Date__c
                     , KOR_Donation__r.KOR_Sponsorship_Type__r.Name
                     , KOR_Zip_Code__c
                     , KOR_Address__c
                     , KOR_Detail_Address__c
                     , KOR_Request_DT__c
                     // Display Control
                     , KOR_Is_Address_Display__c
                     , KOR_Is_Manager_Display__c
                     , KOR_Is_Resident_Display__c // 주민등록번호 출력 여부
                     , KOR_Confirmation_Certificate_Option__c
                     // 발행방법 관련
                     , KOR_Request_DM__c
                     , KOR_Request_Fast_DM__c
                     , KOR_Request_Email__c  
                     , KOR_Request_Fax__c
                     // 발행상태 관련
                     , KOR_DM_Status__c
                     , KOR_Fast_DM_Status__c
                     , KOR_Email_Status__c
                     , KOR_Fax_Status__c
                     // 연관 후원자 정보
                     , KOR_Contact__c
                     , KOR_Contact__r.LastName
                     , KOR_Contact__r.sescore__Supporter_Id__c
//                     , KOR_Contact__r.KOR_Resident_Registration_Number__c         25.08.14 박호연 암호화된 주민등록번호/사업자번호로 추가 및 변경
                     , KOR_Contact__r.KOR_ResidentRegistrationNumber_Encrypted__c
                     , KOR_Contact__r.KOR_Business_Number__c
                     , KOR_Contact__r.KOR_Donor_Type__c                 // 25.08.18 박호연 후원자 유형 추가
                     , KOR_Contact__r.KOR_Address__c
                     , KOR_Contact__r.KOR_Detail_Address__c
                     , KOR_Contact__r.npo02__FirstCloseDate__c
                FROM KOR_Certificate_Issuerance_History__c
                WHERE Id IN : listTargetIds
        ];
    }

    // 후원자 별 후원금 총액을 조회한다.
    public static List<Opportunity> getCertificateRelatedDonation(Set<Id> setContactIds, Date startDate, Date endDate) {
        return [
                SELECT Id
                     , Amount
                     , KOR_Gift_Date__c
                     , npsp__Primary_Contact__c
                     , KOR_Sponsorship_Type__r.Name
                     , KOR_Sponsorship_Type__r.KOR_Code__c
                     , Campaign.sescore__Program_Thematic__r.Name
                     , Campaign.sescore__Campaign_Code__c
                     , KOR_Is_Statutory_Donation__c
                FROM   Opportunity
                WHERE  npsp__Primary_Contact__c IN :setContactIds
                AND    StageName = 'Closed Won'
                AND    KOR_Gift_Date__c >=: startDate
                AND    KOR_Gift_Date__c <=: endDate
                ORDER BY npsp__Primary_Contact__c, KOR_Gift_Date__c ASC
        ];
    }
    
    // 후원자 별 후원금 총액을 조회한다.
    public static List<Opportunity> getCertificateDonationList(Id targetId) {
        return [
                SELECT Id
                     , Amount
                     , KOR_Gift_Date__c
                     , npsp__Primary_Contact__c
                     , KOR_Sponsorship_Type__r.Name
                     , KOR_Sponsorship_Type__r.KOR_Code__c
                     , Campaign.sescore__Program_Thematic__r.Name
                     , Campaign.sescore__Campaign_Code__c
                FROM   Opportunity
                WHERE  (npsp__Primary_Contact__c =: targetId OR Id =: targetId)
                AND    StageName = 'Closed Won'
                ORDER BY npsp__Primary_Contact__c, KOR_Gift_Date__c ASC
        ];
    }
    /******************************************************************/
    /************************** Business Logic ************************/
    /******************************************************************/
    // 증명서 발행번호 업데이트
    @AuraEnabled
    public static void updateIssueranceNumber (List<Id> listTargetIds) {
        List<KOR_Certificate_Issuerance_History__c> listCertificateIssuerance = getCertificateIssueranceHistory(listTargetIds);
        Map<String, Integer> mapMaxSequenceByType = getMaxSequenceByType();
        Set<Id> setUpdateDonationIds = new Set<Id>();
        Integer issueranceSeq = 0;
        String yearMonth = DateTime.now().format('yyyyMM');
        
        // // 발행방법 관련
        // , KOR_Request_DM__c
        // , KOR_Request_Fast_DM__c
        // , KOR_Request_Email__c  
        // , KOR_Request_Fax__c
        // // 발행상태 관련
        // , KOR_DM_Status__c
        // , KOR_Fast_DM_Status__c
        // , KOR_Email_Status__c
        // , KOR_Fax_Status__c
        for(KOR_Certificate_Issuerance_History__c certiIssue : listCertificateIssuerance) {
            if(String.isNotBlank(certiIssue.KOR_Issuerance_Number__c) && !certiIssue.KOR_Request_DM__c  && !certiIssue.KOR_Request_Fast_DM__c) {
                continue;
            }
            else if(String.isBlank(certiIssue.KOR_Issuerance_Number__c) && (certiIssue.KOR_Request_DM__c  || certiIssue.KOR_Request_Fast_DM__c)) {
                if(String.isBlank(certiIssue.KOR_Address__c) || String.isBlank(certiIssue.KOR_Zip_Code__c)) {
                    throw new KOR_CustomException('우편, 빠른 우편 발송 시 주소 정보는 필수입니다.');
                }
            }

            issueranceSeq = Integer.valueOf(mapMaxSequenceByType.get(certiIssue.KOR_Certificate_Type__c));
            issueranceSeq = issueranceSeq == null ? 1 : (issueranceSeq + 1);

            certiIssue.KOR_Issuerance_DT__c = System.now();
            certiIssue.KOR_First_Issuerance_DT__c = System.now();
            certiIssue.KOR_Serial_Number__c = issueranceSeq;
            certiIssue.KOR_Issuerance_Number__c = yearMonth + '_' + String.valueOf(issueranceSeq).leftPad(7, '0') + certiIssue.KOR_Certificate_Type__c;

            // 우편발송일 경우 
            if(certiIssue.KOR_Request_DM__c) {  
                certiIssue.KOR_DM_Status__c = 'Completed';
            }
            // 빠른 우편 발송일 경우
            if(certiIssue.KOR_Request_Fast_DM__c) {
                certiIssue.KOR_Fast_DM_Status__c = 'Completed';
            }
            mapMaxSequenceByType.put(certiIssue.KOR_Certificate_Type__c, issueranceSeq);
            setUpdateDonationIds.add(certiIssue.Id);
        }
        update listCertificateIssuerance;

        updateDonationIssueranceNumber(setUpdateDonationIds);

    }

    // 기부금영수증(PA)일 경우, 연관 증명서상세(KOR_Certificate_Detail__c) 내 후원금(Opportuntiy)에 발행번호와 발행일을 업데이트한다.
    private static void updateDonationIssueranceNumber(Set<Id> setUpdateDonationIds) {
        
        List<KOR_Certificate_Detail__c> listCertificateDetail = [
                SELECT   KOR_Donation__c
                       , KOR_Certificate_Issuerance_History__r.KOR_Issuerance_DT__c
                       , KOR_Certificate_Issuerance_History__r.KOR_Issuerance_Number__c 
                FROM     KOR_Certificate_Detail__c
                WHERE    KOR_Certificate_Issuerance_History__c IN  :setUpdateDonationIds
                AND      KOR_Certificate_Issuerance_History__r.KOR_Certificate_Type__c = 'PA'
                ORDER BY KOR_Certificate_Issuerance_History__r.KOR_Issuerance_Number__c desc
        ];

        Opportunity donation = null;
        Map<Id, Opportunity> mapUpdateDonation = new Map<Id, Opportunity>();

        for(KOR_Certificate_Detail__c certificateDetail : listCertificateDetail){
            
            if(mapUpdateDonation.get(certificateDetail.KOR_Donation__c) == null) {
                if(certificateDetail.KOR_Donation__c != null) {
                    donation = new Opportunity();
                    donation.Id = certificateDetail.KOR_Donation__c;
                    donation.KOR_Issuerance_DT__c     = certificateDetail.KOR_Certificate_Issuerance_History__r.KOR_Issuerance_DT__c;
                    donation.KOR_Issuerance_Number__c = certificateDetail.KOR_Certificate_Issuerance_History__r.KOR_Issuerance_Number__c;
                    mapUpdateDonation.put(donation.Id, donation);
                }
            }
        }

        if(mapUpdateDonation.size() > 0) {
            update mapUpdateDonation.values();
        }
    }

    // 새 발행번호 산출을 위한 각 증명서 유형 별 일련번호(KOR_Serial_Number__c) Max값을 조회한다. 
    public static Map<String, Integer> getMaxSequenceByType() {
        Map<String, Integer> resultMap = new Map<String, Integer>();

        List<AggregateResult> listArr = [
                SELECT   KOR_Certificate_Type__c
                       , MAX(KOR_Serial_Number__c) maxSequence
                FROM     KOR_Certificate_Issuerance_History__c
                WHERE    KOR_Serial_Number__c != null 
                GROUP BY KOR_Certificate_Type__c
        ];

        Integer maxSequence = 0;

        for(AggregateResult arr :listArr) {
            maxSequence = arr.get('maxSequence') != null ? Integer.valueOf((Decimal) arr.get('maxSequence')) : 0;
            resultMap.put((String) arr.get('KOR_Certificate_Type__c'), maxSequence);
        }
        return resultMap; 
    }

    
    /******************************************************************/
    /******************* For PDF View Data Retrieve *******************/
    /******************************************************************/
    // 기부금 영수증(PA) 출력 데이터 리스트 생성
    public static Map<Id, List<WrapperPA>> getCertificatePAList (List<Id> listTargetIds) {
        Map<Id, WrapperPA> mapWrapperPAById = new Map<Id, WrapperPA>();

        Map<Id, Map<String, WrapperDonation>> mapWrapperDonationById = new Map<Id, Map<String, WrapperDonation>>();
        Map<String, WrapperDonation> valueMap = new Map<String, WrapperDonation>();

        WrapperPA wrap_pa = new WrapperPA();
        WrapperDonation wrap_donation = new WrapperDonation();
        WrapperDonation padding_donation = new WrapperDonation();

        List<String> listRowByIssueIntervalSplit = new List<String>();
        String rowByIssueInterval = null;
        Date closeDate = null;

        for(KOR_Certificate_Issuerance_History__c certiIssueHistory : getCertificateIssueranceHistory(listTargetIds)) {
            wrap_pa = new WrapperPA();
            wrap_pa.certificateId   = certiIssueHistory.Id;
            wrap_pa.donorName       = certiIssueHistory.KOR_Contact__r.LastName;
            wrap_pa.issueNumber     = certiIssueHistory.KOR_Issuerance_Number__c;
//            wrap_pa.donorRegNo    = certiIssueHistory.KOR_Contact__r.KOR_Resident_Registration_Number__c;     25.08.14 박호연 암호화 필드 변경으로 매핑 변경
            wrap_pa.donorRegNo      = certiIssueHistory.KOR_Contact__r.KOR_ResidentRegistrationNumber_Encrypted__c;
            wrap_pa.donorBusinessNo = certiIssueHistory.KOR_Contact__r.KOR_Business_Number__c;
            wrap_pa.requestDate     = certiIssueHistory.KOR_Request_DT__c.format('yyyy년 MM월 dd일');
            wrap_pa.donorAddress    = String.isNotBlank(certiIssueHistory.KOR_Address__c) ? certiIssueHistory.KOR_Address__c : '';
            wrap_pa.donorAddress    += String.isNotBlank(certiIssueHistory.KOR_Detail_Address__c) ? (', '+ certiIssueHistory.KOR_Contact__r.KOR_Detail_Address__c) : '';

            // PA 증명서 개행 처리. 띄어쓰기가 없는 24자 이상 donorName 공백 추가. - 25.08.06 박호연 선임 추가
            if (String.isNotBlank(wrap_pa.donorName) && wrap_pa.donorName.length() >= 24 && !wrap_pa.donorName.contains(' ')) {

                Integer insertPos = (Integer) Math.floor(wrap_pa.donorName.length() / 2);
                // 24자에 띄어쓰기 추가
                wrap_pa.donorName = wrap_pa.donorName.substring(0, insertPos)
                        + ' '
                        + wrap_pa.donorName.substring(insertPos);
            }
            // 25.08.14 박호연 매핑 관련 확인 필요
            if(!certiIssueHistory.KOR_Is_Resident_Display__c) {
                if(certiIssueHistory.KOR_Contact__r.KOR_Donor_Type__c == 'IN' && wrap_pa.donorRegNo != null) {
                    wrap_pa.donorRegNo = wrap_pa.donorRegNo.replaceAll('^(\\d{6})(\\d{7})$', '$1-*******');
                } else if(certiIssueHistory.KOR_Contact__r.KOR_Donor_Type__c != 'IN') {
                    wrap_pa.donorRegNo = (wrap_pa.donorBusinessNo != null) ? wrap_pa.donorBusinessNo : wrap_pa.donorRegNo.replaceAll('^(\\d{6})(\\d{7})$', '$1-*******');
                }
            } else if(certiIssueHistory.KOR_Is_Resident_Display__c){
                if(certiIssueHistory.KOR_Contact__r.KOR_Donor_Type__c == 'IN' && wrap_pa.donorRegNo != null) {
                    wrap_pa.donorRegNo = wrap_pa.donorRegNo.replaceAll('^(\\d{6})(\\d{7})$', '$1-$2');
                } else if(certiIssueHistory.KOR_Contact__r.KOR_Donor_Type__c != 'IN') {
                    wrap_pa.donorRegNo = (wrap_pa.donorBusinessNo != null) ? wrap_pa.donorBusinessNo : wrap_pa.donorRegNo.replaceAll('^(\\d{6})(\\d{7})$', '$1-$2');
                }
            }

            if(!certiIssueHistory.KOR_Is_Address_Display__c) {
                wrap_pa.donorAddress = wrap_pa.donorAddress.replaceAll('.{7}$', '*******');
            }
            
            if(certiIssueHistory.KOR_Issuerance_DT__c != null) {
                wrap_pa.issueDate = certiIssueHistory.KOR_Issuerance_DT__c.format('yyyy년 MM월 dd일');
            }
            else {
                wrap_pa.issueDate = '년 월 일';
            }

            mapWrapperPAById.put(certiIssueHistory.Id, wrap_pa);

        }


        for(KOR_Certificate_Detail__c certificateDetail : getAllCertificateDetail(listTargetIds)) {

            wrap_pa = mapWrapperPAById.get(certificateDetail.KOR_Certificate_Issuerance_History__c);
            
            valueMap = mapWrapperDonationById.get(certificateDetail.KOR_Certificate_Issuerance_History__c);
            if(valueMap == null) {
                valueMap = new Map<String, WrapperDonation>();
            }

            closeDate = certificateDetail.KOR_Donation__r.KOR_Gift_Date__c;

            switch on certificateDetail.KOR_Certificate_Issuerance_History__r.KOR_Request_Interval__c {
                when 'Year' {
                    rowByIssueInterval = closeDate.year() + '년'; // '2025년' 
                }
                when 'Month' {
                    rowByIssueInterval = closeDate.year() + '년 ' + closeDate.month() + '월'; // '2025년 5월'
                }
                when 'Day', 'Gift' {
                    rowByIssueInterval = closeDate.year() + '년 ' + closeDate.month() + '월 ' + closeDate.day() + '일'; // '2025년 5월 15일'
                }
            }

            rowByIssueInterval += ('_' + (String.isNotBlank(certificateDetail.KOR_Is_Statutory_Donation__c) ? certificateDetail.KOR_Is_Statutory_Donation__c : 'Designated')); // ex : '2025년 6월_Statutory'

            wrap_donation = valueMap.get(rowByIssueInterval);

            if(wrap_donation == null) {
                wrap_donation = new WrapperDonation();
            }   
            
            listRowByIssueIntervalSplit = rowByIssueInterval.split('_');
            
            wrap_donation.donationDate  = listRowByIssueIntervalSplit[0];

            if(listRowByIssueIntervalSplit.size() > 1) {

                switch on (listRowByIssueIntervalSplit[1]) {
                    when 'Designated' {
                        wrap_donation.isStatutory  = '지정기부금';
                        wrap_donation.donationCode = '40';
                    }
                    when 'Statutory' {
                        wrap_donation.isStatutory  = '법정기부금';
                        wrap_donation.donationCode = '10';
                    }
                }
            }
            
            
            wrap_donation.donationAmount += certificateDetail.KOR_Donation__r.Amount;
            
            if(String.isNotBlank(certificateDetail.KOR_Certificate_Issuerance_History__r.KOR_Issuerance_Number__c)) {
                wrap_donation.preIssued = '(기발행)';
            }

            valueMap.put(rowByIssueInterval, wrap_donation);
            mapWrapperDonationById.put(certificateDetail.KOR_Certificate_Issuerance_History__c, valueMap);
            wrap_pa.totalAmount += certificateDetail.KOR_Donation__r.Amount;
            wrap_pa.listDonation = valueMap.values();

            Integer paddingRows = (MAX_ROW_LENGTH_BY_PAGE - math.mod(wrap_pa.listDonation.size(), MAX_ROW_LENGTH_BY_PAGE));
            
            // 만약 조회된 후원금 목록이 페이지 당 표시 가능한 row 길이보다 작으면 출력용으로 빈 데이터를 생성해준다.
            for (Integer i = 0; i < paddingRows; i++) {
                wrap_pa.listDonation.add(new WrapperDonation());
            }

            mapWrapperPAById.put(certificateDetail.KOR_Certificate_Issuerance_History__c, wrap_pa);
        }

        return refinePAList(mapWrapperPAById);
    }

    private static Map<Id, List<WrapperPA>> refinePAList(Map<Id, WrapperPA> mapWrapperPAById) {
        Map<Id, List<WrapperPA>> resultMap = new Map<Id, List<WrapperPA>>();

        List<WrapperPA> listWrapperPA = new List<WrapperPA>();
        List<WrapperDonation> listDonation = new List<WrapperDonation>();
        
        WrapperPA wrapper_pa;
        Integer originSize    = 1;
        Integer currentSize   = 0;
        Integer currentLoop   = 0;

        for(Id keyId : mapWrapperPAById.keySet()) {
            listWrapperPA = resultMap.get(keyId);
            wrapper_pa    = mapWrapperPAById.get(keyId);
            originSize    = wrapper_pa.listDonation.size();

            if(listWrapperPA == null) {
                listWrapperPA = new List<WrapperPA>();
            }

            // 페이지 최대 출력 행수를 이내인 경우
            if(originSize == 12) {
                listWrapperPA.add(wrapper_pa);
            }
            // 페이지 최대 출력 행수를 초과했을 경우
            else {
                listDonation = new List<WrapperDonation>();

                for(WrapperDonation wrapper_dn : wrapper_pa.listDonation){

                    currentSize++;
                    listDonation.add(wrapper_dn);

                    if(currentSize == MAX_ROW_LENGTH_BY_PAGE) {
                        currentLoop++;

                        WrapperPA newWrapperPA = new WrapperPA(wrapper_pa);
                        newWrapperPA.listDonation = listDonation;

                        listWrapperPA.add(newWrapperPA);
                        resultMap.put(keyId, listWrapperPA);

                        listDonation = new List<WrapperDonation>();
                        currentSize  = 0;
                    }
                }
            }
            resultMap.put(keyId, listWrapperPA);
        }
        return resultMap;
    }

    // 개인 후원확인서(PB) 출력 데이터 리스트 생성
    public static List<WrapperCM> getCertificateList(Id certificateId, String certiType) {
        List<WrapperCM> listWrapperCM = new List<WrapperCM>();
        Date startDate = null;
        Date endDate   = null;
        // 대상 증명서 발급 요청 조회
        List<KOR_Certificate_Issuerance_History__c> listCertiIssueHistory = getCertificateIssueranceHistory(new List<Id>{certificateId});
        List<String> listConfirmationCertificateOption = new List<String>();

        Id contactId  = null;
        Id donationId = null;

        for(KOR_Certificate_Issuerance_History__c certiIssueHistory : listCertiIssueHistory) {
            // 증명서 정보
            WrapperCM wrapper_cm = new WrapperCM();
            wrapper_cm.activity          = certiIssueHistory.KOR_Fundraising_Activity__c;
            wrapper_cm.donationDetail    = certiIssueHistory.KOR_Donation_History__c;
            wrapper_cm.certificateId     = certiIssueHistory.Id;
            wrapper_cm.certiMemo         = certiIssueHistory.KOR_Memo__c;
            wrapper_cm.donorNameEng      = certiIssueHistory.KOR_English_Name__c; // 후원자 영문명
            wrapper_cm.issueNumber       = certiIssueHistory.KOR_Issuerance_Number__c;
            wrapper_cm.donorId           = certiIssueHistory.KOR_Contact__c;
            wrapper_cm.donorName         = certiIssueHistory.KOR_Contact__r.LastName;
            wrapper_cm.donorNumber       = certiIssueHistory.KOR_Contact__r.sescore__Supporter_Id__c;
//            wrapper_cm.donorRegNo    = certiIssueHistory.KOR_Contact__r.KOR_Resident_Registration_Number__c;     25.08.14 박호연 암호화 필드 변경으로 매핑 변경
            wrapper_cm.donorRegNo        = certiIssueHistory.KOR_Contact__r.KOR_ResidentRegistrationNumber_Encrypted__c;
            wrapper_cm.donorBusinessNo   = certiIssueHistory.KOR_Contact__r.KOR_Business_Number__c;
            wrapper_cm.donorAddress      = certiIssueHistory.KOR_Address__c;
            wrapper_cm.firstDonationDate = certiIssueHistory.KOR_Contact__r.npo02__FirstCloseDate__c;
            wrapper_cm.issueDate         = certiIssueHistory.KOR_Issuerance_DT__c != null ? certiIssueHistory.KOR_Issuerance_DT__c : system.now();
            
            if(String.isNotBlank(certiIssueHistory.KOR_Detail_Address__c)){
                wrapper_cm.donorAddress += ', ' + (certiIssueHistory.KOR_Detail_Address__c);
            }
            // 25.08.14 박호연 매핑 관련 확인 필요
            if(!certiIssueHistory.KOR_Is_Resident_Display__c && String.isNotBlank(wrapper_cm.donorRegNo)) {
                wrapper_cm.donorRegNo = wrapper_cm.donorRegNo.replaceAll('^(\\d{6})(\\d{7})$', '$1-*******');
            } else if(certiIssueHistory.KOR_Is_Resident_Display__c && String.isNotBlank(wrapper_cm.donorRegNo)){
                wrapper_cm.donorRegNo = wrapper_cm.donorRegNo.replaceAll('^(\\d{6})(\\d{7})$', '$1-$2');
            }
            if(!certiIssueHistory.KOR_Is_Address_Display__c && String.isNotBlank(wrapper_cm.donorAddress)) {
                wrapper_cm.donorAddress = wrapper_cm.donorAddress.replaceAll('.{7}$', '*******');
            }

            wrapper_cm.startDate = certiIssueHistory.KOR_Donation__c != null ? certiIssueHistory.KOR_Donation__r.KOR_Gift_Date__c : certiIssueHistory.KOR_Start_Date__c;
            wrapper_cm.endDate   = certiIssueHistory.KOR_Donation__c != null ? certiIssueHistory.KOR_Donation__r.KOR_Gift_Date__c : certiIssueHistory.KOR_End_Date__c;
            
            startDate = wrapper_cm.startDate;// ;
            endDate   = wrapper_cm.endDate;// ;
            
            switch on certiType { // 박호연 선임 Start Date 포맷, End Date 포맷 추가
                when 'EB', 'EA', 'EC', 'EF', 'EG' {

                    // 첫 후원일이 시작일보다 이후일 때
                    if(wrapper_cm.firstDonationDate > wrapper_cm.startDate) {
                        wrapper_cm.startDate = wrapper_cm.firstDonationDate;
                    }

                    Date issue = wrapper_cm.issueDate.date();
                    Date formatstartDate = wrapper_cm.startDate;
                    Date formatendDate = wrapper_cm.endDate;

                    List<String> monthNames = new List<String>{
                            '', 'January', 'February', 'March', 'April', 'May', 'June',
                            'July', 'August', 'September', 'October', 'November', 'December'
                    };

                    // Issue Date (영문)
                    wrapper_cm.strIssueDate = monthNames[issue.month()] + ' ' + issue.day() + ', ' + issue.year();

                    // Start/End Date → 기간 형식
                    if (certiIssueHistory.KOR_Donation__c == null && startDate != null && endDate != null) {
                        wrapper_cm.strPeriod ='From ' + monthNames[formatstartDate.month()] + ' ' + formatstartDate.year()
                                + ' to ' + monthNames[formatendDate.month()] + ' ' + formatendDate.year();
                        System.debug('wrapper_cm.strPeriod111' + wrapper_cm.strPeriod);
                    }

                    // 단일 기부일인 경우
                    else if (certiIssueHistory.KOR_Donation__r.KOR_Gift_Date__c != null && certiType != 'EG') {
                        Date giftDate = certiIssueHistory.KOR_Donation__r.KOR_Gift_Date__c;
                        wrapper_cm.strPeriod = monthNames[giftDate.month()] + ' ' + giftDate.day() + ', ' + giftDate.year();
                        System.debug('wrapper_cm.strPeriod222' + wrapper_cm.strPeriod);
                    }
                }
                when 'PB', 'PC', 'PF', 'PG', 'PH' {
                    wrapper_cm.strIssueDate = wrapper_cm.issueDate.format('yyyy년 MM월 dd일');
                    try {

                        if(certiIssueHistory.KOR_Donation__c == null && wrapper_cm.startDate != null && wrapper_cm.endDate != null) {
                            // 첫 후원일이 후원시작일보다 이후인 경우(25.08.01 박호연 선임 추가)
                            if(wrapper_cm.firstDonationDate > wrapper_cm.startDate) {
                                wrapper_cm.startDate = wrapper_cm.firstDonationDate;
                            }
                            wrapper_cm.strPeriod = wrapper_cm.startDate.year() + '년 '
                                                 + wrapper_cm.startDate.month() + '월 ~ '
                                                 + wrapper_cm.endDate.year() + '년 '
                                                 + wrapper_cm.endDate.month() + '월';
                        }
                        // 첫 후원일이 후원시작일보다 이후인 경우 - PG제외 조건 추가(25.08.01 박호연 선임 추가)
                        else if(certiIssueHistory.KOR_Donation__r.KOR_Gift_Date__c != null && certiType != 'PG'){
                            wrapper_cm.strPeriod = certiIssueHistory.KOR_Donation__r.KOR_Gift_Date__c.year() + '년 '
                                                 + certiIssueHistory.KOR_Donation__r.KOR_Gift_Date__c.month() + '월 '
                                                 + certiIssueHistory.KOR_Donation__r.KOR_Gift_Date__c.day() + '일';
                        }
                    }
                    catch(Exception innerErr) {
                        system.debug('innerErr.error : ' + innerErr.getMessage());
                    }
                    system.debug('wrapper_cm.strPeriod  : ' + wrapper_cm.strPeriod );
                }
            }

            if(String.isNotBlank(certiIssueHistory.KOR_Confirmation_Certificate_Option__c)) {
                listConfirmationCertificateOption = certiIssueHistory.KOR_Confirmation_Certificate_Option__c.split(';');
                
                if(listConfirmationCertificateOption.contains('Address')){
                    wrapper_cm.isAddressDisplay = true;
                }
                if(listConfirmationCertificateOption.contains('Period')){
                    wrapper_cm.isDonationPeriod = true;
                }
                if(listConfirmationCertificateOption.contains('Sponsorship Type')){
                    wrapper_cm.isSponsorshipTypeDisplay = true;
                }
                if(listConfirmationCertificateOption.contains('Amount')){
                    wrapper_cm.isAmountDisplay = true;
                }
            }

            // 결과 변수 세팅
            listWrapperCM.add(wrapper_cm);
            contactId  = certiIssueHistory.KOR_Contact__c;
            donationId = certiIssueHistory.KOR_Donation__c;

        }

        Map<Id, CommonDonationWrapper> mapDonationSummary = getDonationSummaryMap(contactId, donationId, startDate, endDate);
        CommonDonationWrapper cdWrapper = new CommonDonationWrapper();

        if(mapDonationSummary.size() > 0) {
            for(WrapperCM wrapper_cm : listWrapperCM) {

                cdWrapper = mapDonationSummary.get(wrapper_cm.donorId);
                
                if(cdWrapper != null) {
                    wrapper_cm.totalAmount = cdWrapper.totalAmount;
                    wrapper_cm.firstDonationDate = cdWrapper.firstDonationDate;
                    wrapper_cm.sponsorShipType   = cdWrapper.sponsorShipTypeName;
                }
            }
        }
        return listWrapperCM;
    }
    
    // 개인/기업 후원확인서(PB, PC) 출력 데이터 리스트 생성
    public static Map<Id, CommonDonationWrapper> getDonationSummaryMap(Id contactId, Id donationId, Date startDate, Date endDate) {
        Map<Id, AggregateResult> mapTotalAmountByContact = new Map<Id, AggregateResult>();

        CommonDonationWrapper wrapper = new CommonDonationWrapper();
 
        List<Opportunity> listDonation = getCertificateDonationList(donationId != null ? donationId : contactId);
                    
        Set<String> setSponsorshipType = new Set<String>();

        if(!listDonation.isEmpty()) {
            wrapper.firstDonationDate   = listDonation[0].KOR_Gift_Date__c;
            wrapper.campaignName        = listDonation[listDonation.size() - 1].Campaign.sescore__Program_Thematic__r.Name;
            wrapper.campaignCode        = listDonation[listDonation.size() - 1].Campaign.sescore__Campaign_Code__c;
            wrapper.sponsorShipTypeName = listDonation[listDonation.size() - 1].KOR_Sponsorship_Type__r.Name;
            wrapper.sponsorShipTypeCode = listDonation[listDonation.size() - 1].KOR_Sponsorship_Type__r.KOR_Code__c;
            
            for(Integer i = 0; i < listDonation.size(); i++ ) {
                wrapper.totalAmount += listDonation[i].Amount;
                setSponsorshipType.add(listDonation[i].KOR_Sponsorship_Type__r.KOR_Code__c);
            }

            if(setSponsorshipType.size() > 1) {
                wrapper.sponsorShipTypeName = wrapper.sponsorShipTypeName + ' 외';
            } else if(wrapper.sponsorShipTypeCode == 'DS01') {
                wrapper.sponsorShipTypeName = wrapper.campaignName;
            }
        }

        return new Map<Id, CommonDonationWrapper>{contactId => wrapper }; 
    }


    /******************************************************************/
    /**************************  Data Wrapper  ************************/
    /******************************************************************/
    // PA : 기부금영수증 관련 데이터 Wrapper
    public class WrapperPA {
        public WrapperPA() {
            totalAmount  = 0;
            listDonation = new List<WrapperDonation>();
        }

        public WrapperPA(WrapperPA wrapper) {
            certificateId = wrapper.certificateId;
            donorId       = wrapper.donorId;
            donorName     = wrapper.donorName;
            donorRegNo    = wrapper.donorRegNo;
            donorAddress  = wrapper.donorAddress;
            totalAmount   = wrapper.totalAmount;
            issueDate     = wrapper.issueDate;
            issueNumber   = wrapper.issueNumber;
            listDonation  = new List<WrapperDonation>();
        }
        
        public Id      certificateId    {get;set;}
        public Id      donorId          {get;set;}
        public String  donorName        {get;set;}
        public String  donorRegNo       {get;set;}
        public String  donorBusinessNo  {get;set;}
        public String  donorAddress     {get;set;}
        public Decimal totalAmount      {get;set;}
        public String  issueDate        {get;set;}  // 증명서 발행일자
        public String  requestDate      {get;set;}  // 증명서 발행요청일
        public String  strIssueYear     {get;set;}  // 증명서 발행연도
        public String  strIssueMonth    {get;set;}  // 증명서 발행월
        public String  strIssueDate     {get;set;}  // 증명서 발행일
        public String  issueNumber      {get;set;}  // 증명서 발행번호
        public List<WrapperDonation> listDonation {get; set;}
    }

    // PA Detail : 기부금영수증 내 후원내역 관련 데이터 Wrapper
    public class WrapperDonation {
        public WrapperDonation() {
            donationAmount = 0;
        }
        public Id      donationId       {get;set;}
        public String  isStatutory      {get;set;}
        public String  donationCode     {get;set;}
        public String  donationDivision {get;set;}
        public String  donationDate     {get;set;}
        public Decimal donationAmount   {get;set;}
        public String  productName      {get;set;}
        public String  productQuantity  {get;set;}
        public String  productAmount    {get;set;}
        public String  preIssued        {get;set;}
        public Boolean isBlankData      {get;set;}
    }
    

    // 기부금 영수증 외 View 출력용 데이터 Wrapper 
    public class WrapperCM {
        public WrapperCM() {
            totalAmount  = 0;
            isDonationPeriod = false;
            isAddressDisplay = false;
            isAmountDisplay = false;
            isSponsorshipTypeDisplay = false;
        }
        // 공통 변수
        public Id       donorId       {get;set;} // 후원자(Contact) Record Id
        public String   donorName     {get;set;} // 후원자명 (개인)
        public String   donorNumber   {get;set;} // 후원자 번호
        public Datetime issueDate     {get;set;} // 증명서 발행일자
        public String   strIssueDate  {get;set;} // 증명서 발행일
        public String   strStartDate  {get;set;} // 증명서 후원시작일
        public String   strEndDate    {get;set;} // 증명서 후원종료일
        public String   strPeriod     {get;set;} // 증명서 발행기간
        public String   issueNumber   {get;set;} // 증명서 발행번호
        public String   certiMemo     {get;set;} // 증명서 메모
        public Id       certificateId {get;set;} // 증명서 요청 Record Id
        // 그 외 특화 
        public Decimal totalAmount       {get;set;} // 총 금액
        public String  donorRegNo        {get;set;} // 후원자 주민등록번호
        public String  donorBusinessNo   {get;set;} // 후원자 사업자번호
        public String  donorAddress      {get;set;} // 후원자 주소
        public String  donationDate      {get;set;} // 후원일자
        public String  activity          {get;set;} // 모금활동
        public String  donationDetail    {get;set;} // 후원내역
        public Date    firstDonationDate {get;set;} // 첫 후원일 (연월)
        public Date    startDate         {get;set;} // 첫 후원일 (연월)
        public Date    endDate           {get;set;} // 첫 후원일 (연월)
        public String  donorNameEng      {get;set;} // 기부금 영문성명
        public String  sponsorshipType   {get;set;} // 후원종류 (2025-07-22 추가) (최신 Gift의 KOR_Sponsorship_Type__c / 단, 후원종류의 코드 값이 DS01인 경우 캠페인명으로 표시 / 단, 영문 증명서인 경우 영문으로 표시)
        public Boolean isDonationPeriod  {get;set;} // 후원기간 출력여부 (2025-07-22 추가)
        public Boolean isAddressDisplay  {get;set;} // 주소 출력여부 (2025-07-22 추가)
        public Boolean isAmountDisplay   {get;set;} // 주소 출력여부 (2025-07-22 추가)
        public Boolean isSponsorshipTypeDisplay {get;set;} // 후원종류 출력여부 (2025-07-22 추가)
    }

    public class CommonDonationWrapper  {
        public CommonDonationWrapper() {
            totalAmount  = 0;
            campaignName = null;
            campaignCode = null;
            sponsorShipTypeName = null;
            sponsorShipTypeCode = null;
            firstDonationDate   = null;
        }
        public Decimal totalAmount         {get;set;}
        public String  sponsorShipTypeName {get;set;}
        public String  sponsorShipTypeCode {get;set;}
        public String  campaignName        {get;set;}
        public String  campaignCode        {get;set;}
        public Date    firstDonationDate   {get;set;}
    }


}