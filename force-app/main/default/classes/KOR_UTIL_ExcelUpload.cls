public class KOR_UTIL_ExcelUpload {
    
    public String sObjName {get;set;}

	public KOR_UTIL_ExcelUpload(ApexPages.StandardSetController controller)  {
		sObjName = ApexPages.currentPage().getParameters().get('sObjName');
	}

    /*
     * 수행 순서  
     * (1) contactId 확인 (기)
     * (2) validation
     * (3) excel insert
     *     - contact matching
     *     - contact upsert
     *     - certificate insert (type : 'Gift' fix)
     */

	 @AuraEnabled
	 public static List<DataWrapper> saveMatchingGiftList(Id donationId, List<DataWrapper> listExcelDatas){
		SavePoint sp = Database.setSavepoint();
		// 대상 무기명 매칭 Gift 조회
		Map<String, Contact> mapInsertContact = new Map<String, Contact>();
		Map<Integer, Opportunity> mapInsertOpportunity = new Map<Integer, Opportunity>();
		try {
			
			// 후원자 정보 생성
			listExcelDatas = doSaveMatchingGiftContact(listExcelDatas);
			// 후원 정보 생성
			listExcelDatas = doSaveMatchingGiftOpportunity(donationId, listExcelDatas);
			// 증명서 발급 요청 생성
			listExcelDatas = doSaveCertificateRequest(donationId, listExcelDatas);
			for(DataWrapper wrapper :listExcelDatas) {
				wrapper.result = '성공';
				wrapper.resultDetail = new List<String>{};
			}
		}
		catch(Exception e) {
			System.debug('saveMatchingGiftList error(' + e.getLineNumber() + ') \n' + e.getStackTraceString());
			for(DataWrapper wrapper :listExcelDatas) {
				wrapper.result = '실패';
				wrapper.resultDetail = new List<String>{e.getMessage()};
			}
			Database.rollback(sp);
		}
		return listExcelDatas;
	}

	
	 // 후원자 정보 생성
	 private static List<DataWrapper> doSaveMatchingGiftContact(List<DataWrapper> listExcelDatas) {
		Map<String, Contact> mapInsertContact = new Map<String, Contact>();
		Contact newContact = new Contact();
		String mapKey = null;

		for (DataWrapper wrapper : listExcelDatas) {
            if(String.isBlank(wrapper.contactRecordId)) {	
				mapKey = wrapper.applicantName + '_' + wrapper.donorRegNo;
				newContact = mapInsertContact.get(mapKey);

				if(newContact == null) {
					newContact = new Contact();
					newContact.LastName = wrapper.applicantName;
					newContact.KOR_Donor_Type__c = 'IN';
					newContact.Email = wrapper.email;
					newContact.KOR_Address__c = wrapper.address;
					newContact.KOR_Zip_Code__c = wrapper.zipCode;
//					newContact.KOR_Resident_Registration_Number__c = wrapper.donorRegNo;        25.08.14 박호연 주민등록번호/사업자번호 필드 매핑 변경
					newContact.KOR_ResidentRegistrationNumber_Encrypted__c = wrapper.donorRegNo;
					newContact.KOR_Business_Number__c = wrapper.donorBusinessNo;
					newContact.RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('KOR_Donor').getRecordTypeId();
					mapInsertContact.put(mapKey, newContact);
				}
			}
		}

		if(!mapInsertContact.isEmpty()) {
			insert mapInsertContact.values();
		}

		for (DataWrapper wrapper : listExcelDatas) {
            if(String.isBlank(wrapper.contactRecordId)) {	
				wrapper.contactRecordId = mapInsertContact.get(wrapper.applicantName + '_' + wrapper.donorRegNo).Id;
			}
		}

		return listExcelDatas;
	 }

	// 후원금 정보 생성
	private static List<DataWrapper> doSaveMatchingGiftOpportunity(Id donationId, List<DataWrapper> listExcelDatas) {
		
		Opportunity newDonation = new Opportunity();
		Map<Integer, Opportunity> mapInsertGift = new Map<Integer, Opportunity>();

		Opportunity originDonation = getDonation(donationId);

        for(DataWrapper wrapper : listExcelDatas) {
			newDonation = new Opportunity();
			// 고정 값 세팅
            newDonation.StageName = 'Closed Won';
			// 원본 무기명  Gift 값 세팅 (기본 정보)
			newDonation.Type = originDonation.Type;
			newDonation.AccountId = originDonation.AccountId;
			newDonation.CampaignId = originDonation.CampaignId;
			newDonation.RecordTypeId = originDonation.RecordTypeId;
			newDonation.KOR_Fund_Type__c = originDonation.KOR_Fund_Type__c;
			newDonation.KOR_Sponsorship_Type__c = originDonation.KOR_Sponsorship_Type__c;
			newDonation.KOR_Is_Statutory_Donation__c = originDonation.KOR_Is_Statutory_Donation__c;
			newDonation.KOR_Origin_Gift__c = originDonation.Id;
			// 원본 무기명  Gift 값 세팅 (결제 정보)
			newDonation.KOR_Gift_Date__c             = originDonation.KOR_Gift_Date__c;
			newDonation.sescore__Payment_Method__c   = originDonation.sescore__Payment_Method__c;
			newDonation.KOR_Bank_Card_Name__c        = originDonation.KOR_Bank_Card_Name__c;
			newDonation.KOR_Bank_Card_Holder_Name__c = originDonation.KOR_Bank_Card_Holder_Name__c;
			newDonation.sescore__Card_Token__c       = originDonation.sescore__Card_Token__c;
			newDonation.KOR_Account_Card_Number__c   = originDonation.KOR_Account_Card_Number__c;
			newDonation.sescore__Payment_Gateway__c  = originDonation.sescore__Payment_Gateway__c;
			newDonation.sescore__Opportunity_Mandate__c = originDonation.sescore__Opportunity_Mandate__c;
			// 사용자 입력 값 세팅 
			newDonation.npsp__Primary_Contact__c = wrapper.contactRecordId;
			newDonation.Amount = Decimal.valueOf(wrapper.donationAmount);
			newDonation.CloseDate = Date.valueOf(wrapper.donationCloseDate);

            mapInsertGift.put(wrapper.idx, newDonation);
		}

		if(!mapInsertGift.isEmpty()) {
			insert mapInsertGift.values();
		}

		for (DataWrapper wrapper : listExcelDatas) {
            if(String.isBlank(wrapper.matchingGiftId)) {	
				wrapper.matchingGiftId = mapInsertGift.get(wrapper.idx).Id;
			}
		}

		return listExcelDatas;
	 }

	// 영수증 발급 신청 정보 생성
	private static List<DataWrapper> doSaveCertificateRequest(Id donationId, List<DataWrapper> listExcelDatas) {
		List<KOR_Certificate_Issuerance_History__c> listInsertCertificate = new List<KOR_Certificate_Issuerance_History__c>();
		KOR_Certificate_Issuerance_History__c newCertificate = new KOR_Certificate_Issuerance_History__c();

		Opportunity originDonation = getDonation(donationId);

		for (DataWrapper wrapper : listExcelDatas) {
			
			system.debug('[' + wrapper.idx + '] wrapper.requestDM : ' + wrapper.requestDM);
			system.debug('[' + wrapper.idx + '] wrapper.requestFax : ' + wrapper.requestFax);
			system.debug('[' + wrapper.idx + '] wrapper.requestEmail : ' + wrapper.requestEmail);

			if(!(String.isNotBlank(wrapper.requestDM) && wrapper.requestDM == 'OK') && !(String.isNotBlank(wrapper.requestFax) && wrapper.requestFax == 'OK') && !(String.isNotBlank(wrapper.requestEmail) && wrapper.requestEmail == 'OK')) {
				continue;
			}
			
			newCertificate = new KOR_Certificate_Issuerance_History__c();
			// 고정값
			newCertificate.KOR_Certificate_Type__c    = 'PA';   
			newCertificate.KOR_Request_Interval__c    = 'Gift';
			newCertificate.KOR_Is_Attach__c           = false;
			newCertificate.KOR_Is_Excel_Uploaded__c   = true; 
			newCertificate.KOR_Is_Address_Display__c  = true; 
			newCertificate.KOR_Request_DT__c          = System.now();
			// 사용자 입력 값
			newCertificate.KOR_Fax__c                 = wrapper.fax; 
			newCertificate.KOR_Email__c               = wrapper.email;
			newCertificate.KOR_Zip_Code__c            = wrapper.zipCode;
			newCertificate.KOR_Contact__c             = wrapper.contactRecordId;
			newCertificate.KOR_Donation__c            = wrapper.matchingGiftId;
			newCertificate.KOR_Recipient_Name__c      = wrapper.recipientName; // 신청자 명
			newCertificate.KOR_Applicant_Name__c      = wrapper.applicantName; // 수령자 명
			newCertificate.KOR_Address__c             = wrapper.recipientAddress; // recipientAddress  < 이걸로 바꿔야 하는지?
			newCertificate.KOR_Request_DM__c          = (String.isNotBlank(wrapper.requestDM) && wrapper.requestDM  == 'OK') ? true : false;  
			newCertificate.KOR_Request_Fax__c         = (String.isNotBlank(wrapper.requestFax) && wrapper.requestFax == 'OK') ? true : false; 
			newCertificate.KOR_Request_Email__c       = (String.isNotBlank(wrapper.requestEmail) && wrapper.requestEmail == 'OK') ? true : false;
			newCertificate.KOR_Donation_Amount__c     = Decimal.valueOf(wrapper.donationAmount); 
			newCertificate.KOR_Matched_Company__c     = originDonation.AccountId;
			newCertificate.KOR_Donation_Close_Date__c = originDonation.CloseDate != null ? originDonation.CloseDate : Date.valueOf(wrapper.donationCloseDate);

			listInsertCertificate.add(newCertificate);
		}
		
		if(!listInsertCertificate.isEmpty()) {
			List<Database.SaveResult> saveResults = Database.insert(listInsertCertificate, true);
		}
		
		return listExcelDatas;
	}



	private static Map<String, Id> getContactByRegNoMap(List<DataWrapper> listExcelDatas) {
		Map<String, Id> resultMap = new Map<String, Id>();
		List<String> listRegNo = new List<String>();
		String mapKey = null;

		for(DataWrapper wrapper : listExcelDatas) {
//          25.08.14 박호연 donorBusinessNo 변수 추가
//			if(String.isBlank(wrapper.contactRecordId)) {
//				listRegNo.add(wrapper.donorRegNo);
//			}
            if (String.isBlank(wrapper.contactRecordId)) {
                if (String.isNotBlank(wrapper.donorRegNo)) {
                    listRegNo.add(wrapper.donorRegNo);
                }
                if (String.isNotBlank(wrapper.donorBusinessNo)) {
                    listRegNo.add(wrapper.donorBusinessNo);
                }
            }
		}

		List<Contact> listContact = [
			SELECT Id
			     , Email
			     , LastName
			     , KOR_Address__c
			     , KOR_Zip_Code__c
			     , KOR_Resident_Registration_Number__c
                 , KOR_ResidentRegistrationNumber_Encrypted__c
                 , KOR_Business_Number__c
			FROM   Contact
			WHERE  KOR_Resident_Registration_Number__c IN: listRegNo
		];

		for(Contact targetContact : listContact) {
			mapKey = targetContact.LastName + '_' + targetContact.KOR_Resident_Registration_Number__c;
			resultMap.put(mapKey, targetContact.Id);
		}

		return resultMap;
	}

	private static Opportunity getDonation(Id donationId) {
		return  [
				SELECT Id
				     , Type
					 , Amount
					 , AccountId // 기업  
					 , CloseDate // 원청구일
					 , CampaignId // 후원 캠페인
					 , RecordTypeId // 레코드유형
					 , KOR_Gift_Date__c // 결제일
					 , KOR_Fund_Type__c // 기금 종류
					 , KOR_Sponsorship_Type__c // 후원 종류
					 , KOR_Is_Statutory_Donation__c // 법정/지정 여부
					 // 결제 정보
					 , sescore__Payment_Method__c
					 , KOR_Bank_Card_Name__c
					 , KOR_Bank_Card_Holder_Name__c
					 , sescore__Card_Token__c
					 , sescore__Opportunity_Mandate__c
					 , KOR_Account_Card_Number__c
					 , KOR_Resident_Registration_Number__c
					 , sescore__Payment_Gateway__c
				FROM   Opportunity
				WHERE  Id =: donationId
		][0];
	}

	public class DataWrapper {
		// 결과 처리 관련 변수
		@AuraEnabled public Integer idx {get;set;}
		@AuraEnabled public String  result {get;set;}
		@AuraEnabled public List<String> resultDetail {get;set;}
		// 증명서 발급요청 레코드 관련 변수
		@AuraEnabled public String contactId {get;set;}
		@AuraEnabled public Id     certificateId {get;set;}     // 증명서 발급신청 RecordId
		@AuraEnabled public String matchedContactId {get;set;}  // 매칭 기업 Id
		@AuraEnabled public String applicantName {get;set;}     // 신청자명
		@AuraEnabled public String donorRegNo {get;set;}        // 주민등록번호
		@AuraEnabled public String donorBusinessNo {get;set;}   // 사업자번호
		@AuraEnabled public String address {get;set;}           // 주소
		@AuraEnabled public String recipientName {get;set;}     // 수신자명
		@AuraEnabled public String recipientAddress {get;set;}  // 수신자주소
		@AuraEnabled public String zipCode {get;set;}           // 우편번호
		@AuraEnabled public String email {get;set;}             // 이메일
		@AuraEnabled public String fax {get;set;}               // 팩스
		@AuraEnabled public String donationAmount {get;set;}    // 후원금
		@AuraEnabled public String donationCloseDate {get;set;} // 후원금 결제일
		@AuraEnabled public String isStatutory {get;set;}       // 지정/법정
		@AuraEnabled public String requestDM {get;set;}         // 발급 방법 : 우편
		@AuraEnabled public String requestEmail {get;set;}      // 발급 방법 : 이메일
		@AuraEnabled public String requestFax {get;set;}        // 발급 방법 : 팩스
		@AuraEnabled public String isStatutoryAPI {get;set;}    // 지정/법정

		@AuraEnabled public Id contactRecordId {get;set;}
		@AuraEnabled public Id matchingGiftId  {get;set;}

	}

	@AuraEnabled
	public static Map<String, Object> getInitData(String templateCode) {
		Id sampleFileId = null;
		List<KOR_Template_Variable__c> listTemplateVariable = new List<KOR_Template_Variable__c>();
		listTemplateVariable = [
				SELECT KOR_Order__c
					 , KOR_Variable_Api__c
					 , KOR_Variable_Label__c
					 , KOR_Template__c
				FROM   KOR_Template_Variable__c
				WHERE  KOR_Template__r.KOR_Template_Code__c =: templateCode
				AND    KOR_Is_Active__c = true
				ORDER BY KOR_Order__c ASC
		];

		sampleFileId = listTemplateVariable.isEmpty() ? null : getTemplateRelatedFile(listTemplateVariable[0].KOR_Template__c);

		return new Map<String, Object>{
			  'sampleFileId' => sampleFileId
			, 'listTemplateVariable' => listTemplateVariable

		};
	}

	public static Id getTemplateRelatedFile (Id templateId) {
		List<ContentDocumentLink> listContentDocumentLink = [
			SELECT ContentDocumentId
			FROM   ContentDocumentLink
			WHERE  LinkedEntityId =: templateId
		];
		system.debug('listContentDocumentLink : ' + listContentDocumentLink);
		return listContentDocumentLink.isEmpty() ? null : listContentDocumentLink[0].ContentDocumentId;
	}

	@AuraEnabled
    public static Map<String, Map<String, Object>> getLookupRecordMap(Map<String, List<String>> paramMap) {
        system.debug('###### getLookupRecordMap start:::');
        Map<String, Map<String, Object>> result = new Map<String, Map<String, Object>>();
        Map<String, Object> valueMap = new Map<String, Object>();
        
        List<String> listContactId = (List<String>) paramMap.get('listContactId'); // 후원자번호 목록
        List<String> listRegNo     = paramMap.get('listRegNo') != null ? (List<String>) paramMap.get('listRegNo') : null;   // 주민등록번호 목록
        List<String> listBizNo     = paramMap.get('listBizNo') != null ? (List<String>) paramMap.get('listBizNo') : null; // 사업자번호 목록 추가 25.08.14 박호연

        // 후원자 번호 기반 Value Map 구성
        Map<String, Contact> mapContactId = new Map<String, Contact>();
        for(Contact target : getContactListByNumber(listContactId)) {
            mapContactId.put(target.sescore__Supporter_Id__c, target);
        }
        result.put('mapContactId', mapContactId);
        // 25.08.14 박호연 맵 구조 변경
		if(listRegNo != null || listBizNo != null){
			result.put('mapDonorRegNo', getMapContactListByRegNo(listRegNo, listBizNo, listContactId));
			result.put('mapPicklistOption', getPicklistOptions());
		}
		return result;
    }

	private static List<Contact> getContactListByNumber(List<String> listContactNumber) {
		return [
			SELECT Id
			     , Name
				 , Email
				//  , KOR_Fax__c
				 , KOR_Zip_Code__c
				 , KOR_Address__c
				 , KOR_Detail_Address__c
				 , KOR_Resident_Registration_Number__c
				 , sescore__Supporter_Id__c
			FROM   Contact
			WHERE  sescore__Supporter_Id__c IN: listContactNumber 			
		];
	}
	
	public static List<Contact> getContactListById(List<Id> listContactRecordId) {
		return [
			SELECT Id
			     , Name
				 , Email
				//  , KOR_Fax__c
				 , KOR_Zip_Code__c
				 , KOR_Address__c
				 , KOR_Detail_Address__c
				 , KOR_Resident_Registration_Number__c
				 , sescore__Supporter_Id__c
			FROM   Contact
			WHERE  Id IN: listContactRecordId 			
		];
	}

	public static Map<String, Map<String, String>> getPicklistOptions () {
        Map<String, Map<String, String>> result = new Map<String, Map<String, String>>();
        Map<String, String> mapPicklist = new Map<String, String>();

        Map<String, SObjectField> fieldsMap = new KOR_Certificate_Issuerance_History__c().getSObjectType().getDescribe().fields.getMap();

        DescribeFieldResult fieldResult;
        String fieldAPIName = '';
        for(String field : fieldsMap.keySet()) {
            fieldResult = fieldsMap.get(field).getDescribe();
            fieldAPIName = fieldResult.getName().replaceAll('KOR_', '').replaceAll('__c', '').replaceAll('_', '').toLowerCase();
            if(fieldResult.getType() == DisplayType.PICKLIST) {
                mapPicklist = getMapPicklist('KOR_Certificate_Issuerance_History__c', fieldResult.getName(), true);
                result.put(fieldAPIName, mapPicklist);
            }
            else if(fieldResult.getType() == DisplayType.BOOLEAN){
                result.put(fieldAPIName, new Map<String, String>{
                        'TRUE' => 'TRUE', 'FALSE' => 'FALSE'
                });
            }
        }

        return result;
    }

	
	public static Map<String, String> getMapPicklist(String ObjectApi_name, String Field_name, Boolean keyIsLabel) {
		Map<String, String> mapPicklist = new Map<String, String>();
		Schema.SObjectType targetType = Schema.getGlobalDescribe().get(ObjectApi_name);
		Sobject Object_name = targetType.newSObject();
		Schema.sObjectType sobject_type = Object_name.getSObjectType();
		Schema.DescribeSObjectResult sobject_describe = sobject_type.getDescribe();
		Map<String, Schema.SObjectField> field_map = sobject_describe.fields.getMap();
		List<Schema.PicklistEntry> pick_list_values = field_map.get(Field_name).getDescribe().getPickListValues();

		for(Schema.PicklistEntry a : pick_list_values) {
			if(keyIsLabel) {
				mapPicklist.put(a.getLabel(), a.getValue());
			}
			else {
				mapPicklist.put(a.getValue(), a.getLabel());
			}
		}
		//System.debug('mapPicklist :: ' + mapPicklist);
		return mapPicklist;
	}

	public static Map<String, Id> getMapContactIdByRegNo(List<String> listRegNo) {
        List<Contact> listContact = [
                SELECT Id, LastName, KOR_Resident_Registration_Number__c
                FROM   Contact
                WHERE  KOR_Resident_Registration_Number__c IN: listRegNo
        ];

        Map<String, Id> mapContactIdByRegNo = new Map<String, Id>();
        
        for(Contact targetContact : listContact) {
            mapContactIdByRegNo.put(targetContact.LastName + '_' + targetContact.KOR_Resident_Registration_Number__c, targetContact.Id);
        }

        return mapContactIdByRegNo;
    }
    // 25.08.14 박호연 getMapContactListByRegNo 전체 구조 변경
	public static Map<String, List<Contact>> getMapContactListByRegNo(List<String> listRegNo, List<String> listBizNo, List<String> listContactId) {
        List<Contact> listContact = [
                SELECT Id, LastName, KOR_Resident_Registration_Number__c, KOR_ResidentRegistrationNumber_Encrypted__c, KOR_Business_Number__c
                FROM   Contact
//                WHERE  KOR_ResidentRegistrationNumber_Encrypted__c IN: listRegNo
                WHERE Id IN :listContactId      // 25.08.14 박호연 Id로 조건절 변경
        ];

//        Map<String, List<Contact>> mapContactIdByRegNo = new Map<String, List<Contact>>();       25.08.14 박호연 리스트 변경
        Map<String, List<Contact>> mapContactKeyToList = new Map<String, List<Contact>>();

        for (Contact contact : listContact) {
            String regNoKey = null;

            // 주민등록번호 기준
            if (!String.isBlank(contact.KOR_ResidentRegistrationNumber_Encrypted__c)
                    && listRegNo.contains(contact.KOR_ResidentRegistrationNumber_Encrypted__c)) {

                regNoKey = contact.LastName + '_' + contact.KOR_ResidentRegistrationNumber_Encrypted__c;
                if (!mapContactKeyToList.containsKey(regNoKey)) {
                    mapContactKeyToList.put(regNoKey, new List<Contact>());
                }
                mapContactKeyToList.get(regNoKey).add(contact);
            }

            // 사업자등록번호 기준
            if (!String.isBlank(contact.KOR_Business_Number__c)
                    && listBizNo.contains(contact.KOR_Business_Number__c)) {

                regNoKey = contact.LastName + '_' + contact.KOR_Business_Number__c;
                if (!mapContactKeyToList.containsKey(regNoKey)) {
                    mapContactKeyToList.put(regNoKey, new List<Contact>());
                }
                mapContactKeyToList.get(regNoKey).add(contact);
            }
        }

        return mapContactKeyToList;
        /**
        * 25.08.14 박호연 사업자 번호 추가하여 수정
                for(Contact targetContact : listContact) {

                    regNoKey = targetContact.LastName + '_' + targetContact.KOR_Resident_Registration_Number__c;

                    innerList = mapContactIdByRegNo.get(regNoKey);

                    if(innerList == null) {
                        innerList = new List<Contact>();
                    }

                    innerList.add(targetContact);

                    mapContactIdByRegNo.put(regNoKey, innerList);
                }
                return mapContactIdByRegNo;
        **/
    }

	@AuraEnabled
	public static void updateOriginDonation(Id donationId, Decimal originAmount) {
		Opportunity updateDonation = new Opportunity();
		updateDonation.Id = donationId;
		updateDonation.Amount = originAmount;
		update updateDonation;
	}


	@AuraEnabled
	public static List<ReturnDMWrapper> saveReturnDMList(List<ReturnDMWrapper> listExcelDatas){
		SavePoint sp = Database.setSavepoint();
		// 대상 무기명 매칭 Gift 조회
		try {
			// 반송 정보 생성
			doRemoveContactZipCode(listExcelDatas);
			// 후원자 우편 번호 제거
			doInsertReturnSendHistory(listExcelDatas);
			for(ReturnDMWrapper wrapper :listExcelDatas) {
				wrapper.result = '성공';
				wrapper.resultDetail = new List<String>{};
			}
		}
		catch(Exception e) {
			System.debug('saveMatchingGiftList error(' + e.getLineNumber() + ') \n' + e.getStackTraceString());
			for(ReturnDMWrapper wrapper :listExcelDatas) {
				wrapper.result = '실패';
				wrapper.resultDetail = new List<String>{e.getMessage()};
			}
			Database.rollback(sp);
		}
		return listExcelDatas;
	}
	

	private static void doRemoveContactZipCode(List<ReturnDMWrapper> listExcelDatas) {
		List<Contact> listUpdateContact = new List<Contact>();
		Contact newContact;
		for(ReturnDMWrapper wrapper : listExcelDatas) {
			if(String.isNotBlank(wrapper.contactRecordId)) {	
				newContact = new Contact();
				newContact.Id = wrapper.contactRecordId;
				newContact.KOR_Zip_Code__c = null;
				listUpdateContact.add(newContact);
			}
		}
		if(!listUpdateContact.isEmpty()) {
			update listUpdateContact;
			system.debug('listUpdateContact : ' + listUpdateContact);
		}
	}

	private static void doInsertReturnSendHistory(List<ReturnDMWrapper> listExcelDatas) {
		List<KOR_Send_History__c> listInsertSendHistory = new List<KOR_Send_History__c>();
		KOR_Send_History__c newSendHistory;

		for(ReturnDMWrapper wrapper :listExcelDatas) {
			if(String.isNotBlank(wrapper.contactRecordId)) {
				newSendHistory = new KOR_Send_History__c();
				newSendHistory.KOR_Contact__c = wrapper.contactRecordId;
				newSendHistory.KOR_Send_Channel__c = 'DM';
				newSendHistory.KOR_Send_Status__c = 'returned';
				newSendHistory.KOR_Returned_Date__c = Date.valueOf(wrapper.workDate);
				newSendHistory.KOR_Returned_Reason__c = wrapper.returnReason;
				listInsertSendHistory.add(newSendHistory);
			}
		}

		if(!listInsertSendHistory.isEmpty()){
			insert listInsertSendHistory;
			system.debug('listInsertSendHistory : ' + listInsertSendHistory);
		}
	}
	
	public class ReturnDMWrapper {
		// 결과 처리 관련 변수
		@AuraEnabled public Integer idx {get;set;}
		@AuraEnabled public String  result {get;set;}
		@AuraEnabled public List<String> resultDetail {get;set;}
		// 증명서 발급요청 레코드 관련 변수
		@AuraEnabled public String contactId       {get;set;} // 후원자번호  
		@AuraEnabled public String workDate        {get;set;} // 신청자명
		@AuraEnabled public String returnReason    {get;set;} // 사업자번호
		@AuraEnabled public String workDescription {get;set;} // 작업명
		@AuraEnabled public Id contactRecordId     {get;set;}
	}


	
	@AuraEnabled
    public static Map<String, String> getLookupRecordMapReward(List<String> listRewardHistoryKey) {
		Map<String, String> mapResult = new Map<String, String>();

        List<String> listContactId    = new List<String>(); // 후원자번호 목록
        List<String> listRewardCode   = new List<String>(); // 리워드상품코드 목록
        List<String> listCampaignCode = new List<String>(); // 캠페인코드 목록
		List<String> listSplitKey     = new List<String>();

		system.debug('listRewardHistoryKey : ' + listRewardHistoryKey);
		for(String strKey : listRewardHistoryKey) {
			mapResult.put(strKey, null);

			listSplitKey = strKey.split('#');
			listContactId.add(listSplitKey[0]);
			listRewardCode.add(listSplitKey[1]);
			listCampaignCode.add(listSplitKey[2]);
		}

		system.debug('listContactId : ' + listContactId);
		system.debug('listRewardCode : ' + listRewardCode);
		system.debug('listCampaignCode : ' + listCampaignCode);

		List<KOR_Reward_Delivery_History__c> listRewardDeliveryHistory = [
			SELECT Id, KOR_Contact__r.sescore__Supporter_Id__c, KOR_Reward_Product__r.Name, KOR_Campaign__r.Name 
			FROM   KOR_Reward_Delivery_History__c
			WHERE  KOR_Contact__r.sescore__Supporter_Id__c IN: listContactId
			AND    KOR_Campaign__r.Name IN :listCampaignCode
			AND    KOR_Reward_Product__r.Name IN: listRewardCode 
		];

		String strKey = '';
		system.debug('listRewardDeliveryHistory : ' + listRewardDeliveryHistory);

		for(KOR_Reward_Delivery_History__c obj :listRewardDeliveryHistory) {
			strKey = obj.KOR_Contact__r.sescore__Supporter_Id__c + '#' + obj.KOR_Reward_Product__r.Name + '#' + obj.KOR_Campaign__r.Name;
			system.debug('strKey : ' + strKey);
			if(mapResult.containsKey(strKey)) {
				system.debug('strKmapResult.containsKey!!!!!!!!!!');
				mapResult.put(strKey, obj.Id);
			}
		}
		system.debug('mapResult : ' + mapResult);

		return mapResult;
    }

	
	@AuraEnabled
	public static List<ReturnRewardWrapper> saveReturnRewardList(List<ReturnRewardWrapper> listExcelDatas){
		SavePoint sp = Database.setSavepoint();
		try {
			// 반송 정보 생성
			doRewardDeliveryHistoryUpdate(listExcelDatas);

			for(ReturnRewardWrapper wrapper :listExcelDatas) {
				wrapper.result = '성공';
				wrapper.resultDetail = new List<String>{};
			}
		}
		catch(Exception e) {
			System.debug('saveMatchingGiftList error(' + e.getLineNumber() + ') \n' + e.getStackTraceString());
			for(ReturnRewardWrapper wrapper :listExcelDatas) {
				wrapper.result = '실패';
				wrapper.resultDetail = new List<String>{e.getMessage()};
			}
			Database.rollback(sp);
		}
		return listExcelDatas;
	}
	

	private static void doRewardDeliveryHistoryUpdate(List<ReturnRewardWrapper> listExcelDatas) {
		List<KOR_Reward_Delivery_History__c> listUpdateRewardHistory = new List<KOR_Reward_Delivery_History__c >();
		KOR_Reward_Delivery_History__c  newRewardHistory;
		for(ReturnRewardWrapper wrapper : listExcelDatas) {
			if(String.isNotBlank(wrapper.rewardHistoryRecordId)) {	
				newRewardHistory = new KOR_Reward_Delivery_History__c ();
				newRewardHistory.Id = wrapper.rewardHistoryRecordId;
				newRewardHistory.KOR_Processing_Status__c = 'Returned';
				newRewardHistory.KOR_Return_Date__c = Date.valueOf(wrapper.returnDate);
				listUpdateRewardHistory.add(newRewardHistory);
			}
		}
		if(!listUpdateRewardHistory.isEmpty()) {
			update listUpdateRewardHistory;
			system.debug('listUpdateRewardHistory : ' + listUpdateRewardHistory);
		}
	}
	
	
	public class ReturnRewardWrapper {
		// 결과 처리 관련 변수
		@AuraEnabled public Integer idx {get;set;}
		@AuraEnabled public String  result {get;set;}
		@AuraEnabled public List<String> resultDetail {get;set;}
		// 증명서 발급요청 레코드 관련 변수
		@AuraEnabled public String contactId    {get;set;} // 후원자번호  
		@AuraEnabled public String rewardCode   {get;set;} // 신청자명
		@AuraEnabled public String campaignCode {get;set;} // 사업자번호
		@AuraEnabled public String returnDate   {get;set;} // 작업명
		@AuraEnabled public Id rewardHistoryRecordId  {get;set;}
	}



	// private static Map<String, String> getMapRewardByCode(List<String> listParam) {
	// 	Map<String, String> mapResult = new Map<String, String>();
	// 	for(Contact target : [SELECT Id, sescore__Supporter_Id__c FROM Contact WHERE sescore__Supporter_Id__c IN: listParam]){
	// 		mapResult.put(target.sescore__Supporter_Id__c, target.Id);
	// 	}
	// 	return mapResult;
	// }

	// private static Map<String, String> getMapContactByNumber(List<String> listParam) {
	// 	Map<String, String> mapResult = new Map<String, String>();
	// 	for(Contact target : [SELECT Id, Name FROM KOR_Reward_Product__c  WHERE Name IN: listParam]){
	// 		mapResult.put(target.Name, target.Id);
	// 	}
	// 	return mapResult;
	// }
	
	// private static Map<String, String> getMapCampaignByCode(List<String> listParam) {
	// 	Map<String, String> mapResult = new Map<String, String>();
	// 	for(Contact target : [SELECT Id, Name FROM Campaign WHERE Name IN: listParam]){
	// 		mapResult.put(target.Name, target.Id);
	// 	}
	// 	return mapResult;
	// }

}