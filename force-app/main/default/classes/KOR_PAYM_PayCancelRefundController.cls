/************************************************************************************
 * File Name   		:
 * Author	  		: sj.Kang
 * Date				: 2025-07-04
 * Tester	  		:
 * Description 		:
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
 *  1.0      2025-07-04        sj.Kang            Create
 * **********************************************************************************/
public without sharing class KOR_PAYM_PayCancelRefundController {

    @AuraEnabled
    public static DataWrapper getInitData(Id recordId) {
        System.debug('recordId > ' + recordId);
        /*Map<String, Object> mapResult = new Map<String, Object>();
        return mapResult;*/
        DataWrapper objWrapper = new DataWrapper();

        Date dateFrom = Date.newInstance(Date.today().addMonths(-12).year(), Date.today().addMonths(-12).month(), 1);
        Date dateTo = Date.today().addMonths(12);

        objWrapper.recordId = recordId;
        objWrapper.dateFrom = dateFrom;
        objWrapper.dateTo = dateTo;

        Schema.SObjectType sObjType = recordId.getSobjectType();
        // Describe 정보에서 API Name 추출
        Schema.DescribeSObjectResult describe = sObjType.getDescribe();
        String objectName =  describe.getName();
        System.debug('objectName > ' + objectName);
        objWrapper.objectApiName = objectName;

        if(objectName == 'npe03__Recurring_Donation__c') {
            npe03__Recurring_Donation__c objPledge = [SELECT Id, npe03__Contact__r.AccountId, npe03__Contact__c,npe03__Recurring_Donation_Campaign__c, KOR_Sponsorship_Type__c,npe03__Amount__c FROM npe03__Recurring_Donation__c WHERE Id =: recordId][0];
            objWrapper.contactId = objPledge.npe03__Contact__c;
            objWrapper.campaignId = objPledge.npe03__Recurring_Donation_Campaign__c;
            objWrapper.sponsorshipTypeId = objPledge.KOR_Sponsorship_Type__c;
            objWrapper.accountId = objPledge.npe03__Contact__r.AccountId;
            objWrapper.recurringAmount = objPledge.npe03__Amount__c;
        } else if(objectName == 'Contact') {
            Contact objContact = [SELECT Id, AccountId FROM Contact WHERE Id =: recordId][0];
            objWrapper.contactId = recordId;
            objWrapper.accountId = objContact.AccountId;
        }
        return objWrapper;
    }
    @AuraEnabled
    public static List<DonationDetailWrapper> getDonationList (String contactId, String targetObject, String recordId, Date dateFrom, Date dateTo, String strType) {
        System.debug('contactId > ' + contactId);
        System.debug('targetObject > ' + targetObject);
        System.debug('recordId > ' + recordId);
        System.debug('dateFrom >' + dateFrom);
        System.debug('dateTo > ' + dateTo);
        System.debug('dateTo > ' + strType);
        List<Opportunity> listOpportunity = new List<Opportunity>();
        List<DonationDetailWrapper> listDonationDetails = new List<DonationDetailWrapper>();
        String strQuery = '';
        strQuery += 'SELECT    ';
        strQuery += '   Name, Id, ContactId, npe03__Recurring_Donation__r.name, CloseDate, StageName, Amount, npe03__Recurring_Donation__r.sescore__Stage__c, KOR_Billing_Result_Code__c,KOR_Billing_Result_Description__c,Campaign.Name';
        strQuery += ',  sescore__Payment_Method__c, KOR_Bank_Card_Name__r.Name,sescore__Payment_Reference__c, KOR_Approval_Number__c, Type, npsp__Ask_Date__c, KOR_Bank_Card_Name__c';
        strQuery += ',  KOR_Bank_Card_Holder_Name__c, KOR_Account_Card_Number__c, KOR_Resident_Registration_Number__c, sescore__Card_Token__c, tolabel(StageName) StageNameLabel, KOR_Gift_Date__c, KOR_Closed_Won_Payment__c, tolabel(sescore__Payment_Method__c) PaymentMethodtolabel';
        strQuery += '   FROM    Opportunity';
        strQuery += '   WHERE    ContactId  =: contactId';
        if(targetObject == 'npe03__Recurring_Donation__c') {
            strQuery += '   AND    npe03__Recurring_Donation__c =: recordId';
        }
        if(strType == 'Cancel') {
            strQuery += ' AND StageName = \'Closed Won\'';
            if(!String.isEmpty(String.valueOf(dateFrom))) {
                strQuery += ' AND KOR_Gift_Date__c >= :dateFrom';
            }
            if(!String.isEmpty(String.valueOf(dateTo))) {
                strQuery += ' AND KOR_Gift_Date__c <= :dateTo';
            }
        } else if (strType == 'Pay') {
            if(!String.isEmpty(String.valueOf(dateFrom))) {
                strQuery += ' AND CloseDate >= :dateFrom';
            }
            if(!String.isEmpty(String.valueOf(dateTo))) {
                strQuery += ' AND CloseDate <= :dateTo';
            }
            strQuery += '   AND    StageName IN (\'Closed Lost\',\'Pledged\')';
        }
        strQuery += '   ORDER BY CloseDate desc';

        listOpportunity = Database.query(strQuery);
        for(Opportunity obj : listOpportunity) {
            listDonationDetails.add(new DonationDetailWrapper(obj));
        }
        return listDonationDetails;
    }

    //취소환불 Component 에서 재무 환불 요청 [Button] click 시, 계좌 결제수단 목록을 리턴
    @AuraEnabled
    public static List<Map<String, Object>> getAccountMandateInfo(String contactId) {
        List<Map<String, Object>> listResult = new List<Map<String, Object>>();
        List<sescore__Mandate__c> listMandate = new List<sescore__Mandate__c>();
        listMandate = [
                SELECT  Id, KOR_Bank_Card_Name__r.Name, KOR_Account_Card_Number__c, KOR_Bank_Card_Holder_Name__c,KOR_Bank_Card_Name__c
                FROM    sescore__Mandate__c
                WHERE   sescore__Contact__c =: contactId
                AND     KOR_Is_Auth_Account__c = TRUE
                AND     sescore__Payment_Method__c = 'CMS'
        ];
        System.debug('listMandate size > ' + listMandate.size());
        if(listMandate.size() > 0) {
            for(sescore__Mandate__c obj: listMandate) {
                Map<String, Object> objResult = new Map<String, Object>();

                //환불정보 새로운 SET 에 담기
                objResult.put('financeAccountNumber', obj.KOR_Account_Card_Number__c);
                objResult.put('financeBankName', obj.KOR_Bank_Card_Name__r.Name);
                objResult.put('financeBankHolderName', obj.KOR_Bank_Card_Holder_Name__c);
                objResult.put('financeInfo', obj.KOR_Bank_Card_Name__r.Name + ' ' + obj.KOR_Account_Card_Number__c);
                listResult.add(objResult);
            }

        }
        return listResult;
    }

    @AuraEnabled
    public static Map<String, Object>  requestCancelRefund (Map<String, Object> mapRefundPaymentInfo, String listSelected, Boolean isFinancialRefund) {
        Map<String, Object> mapReturn = new Map<String, Object>();
        String resultMsg = 'Success^||^요청이 완료 되었습니다.';
        System.debug('isFinancialRefund > ' + isFinancialRefund);
        //Donation Id Set
        Set<Id> setDonationIds = new Set<Id>();
        //BDM Set

        //취소환불용 청구입금마스터
        Id strBDMCancelRefund = Schema.SObjectType.KOR_Billing_Deposit_Master__c.getRecordTypeInfosByDeveloperName().get('KOR_Cancel_Refund').getRecordTypeId();
        System.debug('mapRefundPaymentInfo.get(\'bankCardId\') > ' + mapRefundPaymentInfo.get('bankCardId'));
        List<DonationDetailWrapper> listDonationDetails = (List<DonationDetailWrapper>) JSON.deserialize(listSelected, List<DonationDetailWrapper>.class);

        Opportunity objPaidOpp = new Opportunity();
        //Card 일 경우, 취소 청구 입금 마스터의 결제된 청구-입금 마스터를 넣어줌.
        if(listDonationDetails[0].PaymentMethod == 'Card' || listDonationDetails[0].PaymentMethod == 'Naver Pay'){
            objPaidOpp = [
                    SELECT Id, KOR_Closed_Won_Payment__r.KOR_Billing_Deposit_Master__c, KOR_Naver_Chain_Id__c
                    FROM   Opportunity
                    WHERE  Id =: listDonationDetails[0].Id
                    LIMIT  1
            ][0];
        }



        KOR_Billing_Deposit_Master__c objCancelRefundBDM = new KOR_Billing_Deposit_Master__c();
        try {
            String PaymentMethod = String.valueOf(mapRefundPaymentInfo.get('paymentMethod')); //취소/환불 유형
            System.debug('PaymentMethod >> ' + PaymentMethod);
            //취소환불용 BDM 생성
            objCancelRefundBDM.RecordTypeId = strBDMCancelRefund;
            objCancelRefundBDM.Contact__c = mapRefundPaymentInfo.containsKey('contactId') && mapRefundPaymentInfo.get('contactId') != null ? String.valueOf(mapRefundPaymentInfo.get('contactId')) : null; // 후원자
            if(isFinancialRefund == true) {
                //재무환불정보
                objCancelRefundBDM.KOR_Status__c = 'Request FinanceTeam'; //상태
                } else {
                //결제취소/환불정보
                objCancelRefundBDM.KOR_Status__c = 'Request Refund'; //상태
                objCancelRefundBDM.KOR_Payment_Reference__c = mapRefundPaymentInfo.containsKey('reference') && mapRefundPaymentInfo.get('reference') != null ? String.valueOf(mapRefundPaymentInfo.get('reference')) : null; // 주문번호
                objCancelRefundBDM.KOR_Approval_Number__c = mapRefundPaymentInfo.containsKey('approvalNumber') && mapRefundPaymentInfo.get('approvalNumber') != null ? String.valueOf(mapRefundPaymentInfo.get('approvalNumber')) : null; // 승인번호
                objCancelRefundBDM.KOR_Resident_Registration_Number__c = mapRefundPaymentInfo.containsKey('residentRegistrationNumber') && mapRefundPaymentInfo.get('residentRegistrationNumber') != null ? String.valueOf(mapRefundPaymentInfo.get('residentRegistrationNumber')) : null; // 생년월일/사업자등록번호
                objCancelRefundBDM.KOR_Card_Token__c = mapRefundPaymentInfo.containsKey('cardToken') && mapRefundPaymentInfo.get('cardToken') != null ? String.valueOf(mapRefundPaymentInfo.get('cardToken')) : null; // 카드 토큰(BillKey)
            }
            objCancelRefundBDM.KOR_Bank_Card_Name__c = mapRefundPaymentInfo.containsKey('bankCardId') && mapRefundPaymentInfo.get('bankCardId') != null ? String.valueOf(mapRefundPaymentInfo.get('bankCardId')) : null; // 은행/카드사명
            objCancelRefundBDM.KOR_Refund_Bank_Account_Holder_Name__c = mapRefundPaymentInfo.containsKey('financeBankHolderName') && mapRefundPaymentInfo.get('financeBankHolderName') != null ? String.valueOf(mapRefundPaymentInfo.get('financeBankHolderName')) : null; // 예금주/카드소유자명
            objCancelRefundBDM.KOR_Refund_Bank_Account_Number__c = mapRefundPaymentInfo.containsKey('financeAccountNumber') && mapRefundPaymentInfo.get('financeAccountNumber') != null ? String.valueOf(mapRefundPaymentInfo.get('financeAccountNumber')) : null; // 계좌/카드번호
            objCancelRefundBDM.KOR_RefundBank_Name__c = mapRefundPaymentInfo.containsKey('financeBankName') && mapRefundPaymentInfo.get('financeBankName') != null ? String.valueOf(mapRefundPaymentInfo.get('financeBankName')) : null; // 환불/은행명
            //공통 정보
            objCancelRefundBDM.KOR_CancelRefund_Amount__c = mapRefundPaymentInfo.containsKey('totalCancelAmount') && mapRefundPaymentInfo.get('totalCancelAmount') != null ? Integer.valueOf(mapRefundPaymentInfo.get('totalCancelAmount')) : null; // 취소/환불금액
            objCancelRefundBDM.KOR_CancelRefund_Request_Date__c = mapRefundPaymentInfo.containsKey('todayDate') && mapRefundPaymentInfo.get('todayDate') != null ? Date.valueOf(String.valueOf(mapRefundPaymentInfo.get('todayDate')).trim()) : null; // 취소/환불요청일자
            objCancelRefundBDM.KOR_CancelRefund_Request_Reason__c = mapRefundPaymentInfo.containsKey('cancelReason') && mapRefundPaymentInfo.get('cancelReason') != null ? String.valueOf(mapRefundPaymentInfo.get('cancelReason')) : null; // 취소/환불 사유

            if(objPaidOpp != null) {
                objCancelRefundBDM.KOR_Paid_Billing_Depoist_Master__c = objPaidOpp.KOR_Closed_Won_Payment__r.KOR_Billing_Deposit_Master__c;
                objCancelRefundBDM.KOR_Naver_Chain_Id__c = objPaidOpp.KOR_Naver_Chain_Id__c;
            }

            if(isFinancialRefund == true) {
                objCancelRefundBDM.KOR_CancelRefund_Type__c = 'Refund-Account Deposit';
            } else if(PaymentMethod == 'CMS') {
                objCancelRefundBDM.KOR_CancelRefund_Type__c ='Refund-CMS(EB31)';
                objCancelRefundBDM.Payment_Method__c = 'CMS';
            } else if(PaymentMethod == 'Naver Pay') {
                objCancelRefundBDM.KOR_CancelRefund_Type__c ='Cancel-Naver Pay';
                objCancelRefundBDM.Payment_Method__c = 'Naver Pay';
            } else if(PaymentMethod == 'Card') {
                objCancelRefundBDM.KOR_CancelRefund_Type__c ='Cancel-Credit Card';
                objCancelRefundBDM.Payment_Method__c = 'Card';
            } else {
                objCancelRefundBDM.Payment_Method__c = PaymentMethod;
            }
            insert objCancelRefundBDM;
            //todo : 청구 BDM 업데이트 필요

            npe01__OppPayment__c objPayment;
            List<npe01__OppPayment__c> listPayments = new List<npe01__OppPayment__c>();
            //Payment 생성
            for(DonationDetailWrapper objWrapper : listDonationDetails) {
                objPayment = new npe01__OppPayment__c();
                objPayment.KOR_Contact__c = mapRefundPaymentInfo.containsKey('contactId') && mapRefundPaymentInfo.get('contactId') != null ? String.valueOf(mapRefundPaymentInfo.get('contactId')) : null; // 후원자
                objPayment.npe01__Opportunity__c = objWrapper.Id;
                objPayment.npsp__OriginalPayment__c = objWrapper.ClosedWonPayment;
                if(isFinancialRefund == true) {
                    objPayment.sescore__Status__c = 'Request FinanceTeam'; //상태
                    objPayment.KOR_Refund_Bank_Account_Holder_Name__c = mapRefundPaymentInfo.containsKey('financeBankHolderName') && mapRefundPaymentInfo.get('financeBankHolderName') != null ? String.valueOf(mapRefundPaymentInfo.get('financeBankHolderName')) : null;  //환불 예금주명
                    objPayment.KOR_Bank_Account_Number__c = mapRefundPaymentInfo.containsKey('financeAccountNumber') && mapRefundPaymentInfo.get('financeAccountNumber') != null ? String.valueOf(mapRefundPaymentInfo.get('financeAccountNumber')) : null;
                } else {
                    objPayment.sescore__Status__c = 'Request Refund'; //상태
                    objPayment.sescore__Card_Token__c = objWrapper.CardToken;
                    objPayment.sescore__Card_Number_Masked__c = objWrapper.AccountCardNumber != null ? objWrapper.AccountCardNumber.rightPad(4, '0') : null; // 계좌/카드번호 (뒷 4자리 마스킹)
                    objPayment.KOR_Bank_Card_Holder_Name__c = objWrapper.BankCardHolderName;
                    objPayment.KOR_Resident_Registration_Number__c = objWrapper.ResidentRegistrationNumber;
                    objPayment.KOR_Account_Card_Number__c = objWrapper.AccountCardNumber;
                }
                objPayment.KOR_Billing_Deposit_Master__c = objCancelRefundBDM.Id;
                objPayment.npe01__Payment_Method__c = objWrapper.PaymentMethod;
                //objPayment.KOR_Bank_Card_Name__c = objWrapper.BankCardId;
                objPayment.KOR_RefundBank_Name__c = mapRefundPaymentInfo.containsKey('financeBankName') && mapRefundPaymentInfo.get('financeBankName') != null ? String.valueOf(mapRefundPaymentInfo.get('financeBankName')) : null; // 환불/은행명
                objPayment.sescore__Payment_Reference__c = objWrapper.Reference;
                objPayment.KOR_Approval_Number__c = objWrapper.ApprovalNumber;

                if(isFinancialRefund == true) {
                    objPayment.KOR_CancelRefund_Type__c = 'Refund-Account Deposit';
                } else if(PaymentMethod == 'CMS') {
                    objPayment.KOR_CancelRefund_Type__c ='Refund-CMS(EB31)';
                } else if(PaymentMethod == 'Naver Pay') {
                    objPayment.KOR_CancelRefund_Type__c ='Cancel-Naver Pay';
                } else if(PaymentMethod == 'Card') {
                    objPayment.KOR_CancelRefund_Type__c ='Cancel-Credit Card';
                }
                objPayment.KOR_CancelRefund_Amount__c = objWrapper.Amount;
                objPayment.KOR_CancelRefund_Request_Date__c = mapRefundPaymentInfo.containsKey('todayDate') && mapRefundPaymentInfo.get('todayDate') != null ? Date.valueOf(String.valueOf(mapRefundPaymentInfo.get('todayDate')).trim()) : null; // 취소/환불요청일자
                objPayment.KOR_CancelRefund_Request_Reason__c = mapRefundPaymentInfo.containsKey('cancelReason') && mapRefundPaymentInfo.get('cancelReason') != null ? String.valueOf(mapRefundPaymentInfo.get('cancelReason')) : null; // 취소/환불 사유

                //objPayment. 취소환불 담당자
                listPayments.add(objPayment);
            }
            if(!listPayments.isEmpty()) {
                insert listPayments;
            }
            Map<Id, npe01__OppPayment__c> mapPaymentbyDonationId = new Map<Id, npe01__OppPayment__c>();
            List<Opportunity> listUpdateOpp = new List<Opportunity>();
            for(npe01__OppPayment__c obj : listPayments) {
                mapPaymentbyDonationId.put(obj.npe01__Opportunity__c, obj);
            }

            for(DonationDetailWrapper objWrapper : listDonationDetails) {
                Opportunity objOpp = new Opportunity();
                objOpp.Id = objWrapper.Id;
                objOpp.StageName = 'Request Refund';
                if(isFinancialRefund == true) {
                    objOpp.KOR_CancelRefund_Type__c = 'Refund-Account Deposit';
                } else if(PaymentMethod == 'CMS') {
                    objOpp.KOR_CancelRefund_Type__c ='Refund-CMS(EB31)';
                } else if(PaymentMethod == 'Naver Pay') {
                    objOpp.KOR_CancelRefund_Type__c ='Cancel-Naver Pay';
                } else if(PaymentMethod == 'Card') {
                    objOpp.KOR_CancelRefund_Type__c ='Cancel-Credit Card';
                }
                objOpp.KOR_CancelRefund_Amount__c = objWrapper.Amount;
                objOpp.KOR_CancelRefund_Request_Date__c = Date.today();
                objOpp.KOR_CancelRefund_Request_Reason__c = mapRefundPaymentInfo.containsKey('cancelReason') && mapRefundPaymentInfo.get('cancelReason') != null ? String.valueOf(mapRefundPaymentInfo.get('cancelReason')) : null; // 취소/환불 사유
                objOpp.KOR_RefundBank_Name__c = mapRefundPaymentInfo.containsKey('financeBankName') && mapRefundPaymentInfo.get('financeBankName') != null ? String.valueOf(mapRefundPaymentInfo.get('financeBankName')) : null; // 환불/은행명
                objOpp.KOR_Bank_Account_Number__c = mapRefundPaymentInfo.containsKey('financeAccountNumber') && mapRefundPaymentInfo.get('financeAccountNumber') != null ? String.valueOf(mapRefundPaymentInfo.get('financeAccountNumber')) : null;
                objOpp.KOR_Refund_Resident_Registration_Number__c = mapRefundPaymentInfo.containsKey('residentRegistrationNumber') && mapRefundPaymentInfo.get('residentRegistrationNumber') != null ? String.valueOf(mapRefundPaymentInfo.get('residentRegistrationNumber')) : null; // 생년월일/사업자등록번호
                objOpp.KOR_Refund_Bank_Account_Holder_Name__c = mapRefundPaymentInfo.containsKey('financeBankHolderName') && mapRefundPaymentInfo.get('financeBankHolderName') != null ? String.valueOf(mapRefundPaymentInfo.get('financeBankHolderName')) : null; // 예금주/카드소유자명
                listUpdateOpp.add(objOpp);
            }
            if(!listUpdateOpp.isEmpty()){
                update listUpdateOpp;
            }


        } catch(Exception e) {
            resultMsg = 'error^||^요청에 실패하였습니다. 실패사유 : ' + e.getMessage() + ' ' + e.getLineNumber();
        }

        mapReturn.put('resultBDM', objCancelRefundBDM.Id);
        mapReturn.put('resultMsg', resultMsg);
        return mapReturn;
    }

    @AuraEnabled
    public static List<MandateDetailWrapper> getMandateList(String contactId) {
        List<MandateDetailWrapper> listResult = new List<MandateDetailWrapper>();

        List<sescore__Mandate__c> listMandate = [
                SELECT Id, KOR_Bank_Card_Name__r.Name, KOR_Bank_Card_Name__r.KOR_Description__c,KOR_Bank_Card_Name__c,
                        KOR_Account_Card_Number__c, KOR_Bank_Card_Holder_Name__c, KOR_Evidence_Path__c,
                        sescore__Card_Token__c, sescore__Payment_Method__c,
                        KOR_Immediate_CMS_Evidence_Path__c, KOR_Immediate_CMS_Consent_DateTime__c,
                        KOR_Immediate_CMS_Key__c, KOR_Immediate_CMS_Member_Id__c,KOR_Resident_Registration_Number__c,KOR_Card_Expiry__c,KOR_fm_Sub_Name3__c
                FROM sescore__Mandate__c
                WHERE sescore__Contact__c = :contactId
                AND sescore__Is_Active__c = TRUE
                AND sescore__Payment_Method__c IN ('CMS', 'Card','Naver Pay')
        ];
        System.debug('listMandate > ' + listMandate);


        KOR_Common_Code__c objCommonCode = new KOR_Common_Code__c();
        objCommonCode = [
                SELECT Id
                FROM   KOR_Common_Code__c
                WHERE  KOR_Code__c = 'CCSS' //삼성카드
                LIMIT  1
        ];
        for (sescore__Mandate__c obj : listMandate) {
            listResult.add(new MandateDetailWrapper(obj));
            System.debug('KOR_fm_Sub_Name3__c : ' + obj.KOR_fm_Sub_Name3__c);
        }
        MandateDetailWrapper NewCardInfo = new MandateDetailWrapper();
        NewCardInfo.MandateLabel = '일시 카드 정보 등록';
        NewCardInfo.isNew = 'true';
        NewCardInfo.PaymentMethod = 'Card';
        NewCardInfo.BankOrCardNameId = objCommonCode.Id;
        NewCardInfo.BankOrCardName = '삼성카드';
        listResult.add(NewCardInfo);
        /*
        MandateDetailWrapper NewAccountInfo = new MandateDetailWrapper();
        NewAccountInfo.MandateLabel = '일시 계좌 정보 등록';
        NewAccountInfo.isNew = true;
        NewAccountInfo.PaymentMethod = 'CMS';
        listResult.add(NewAccountInfo);*/

        return listResult;
    }

    @AuraEnabled
    public static String doPayment(String contactId, String listSelected, String selectedMandate, String totalAmount, String commonCodeId) {
        String resultMsg = 'Success^||^결제가 완료 되었습니다.';
        List<DonationDetailWrapper> listDonationDetails = (List<DonationDetailWrapper>) JSON.deserialize(listSelected, List<DonationDetailWrapper>.class);
        MandateDetailWrapper mandateDetails = (MandateDetailWrapper) JSON.deserialize(selectedMandate, MandateDetailWrapper.class);
        System.debug('contactId > ' + contactId);
        System.debug('listDonationDetails > ' + listDonationDetails);
        System.debug('mandateDetails > ' + mandateDetails);
        System.debug('totalAmount > ' + totalAmount);
        System.debug('commonCodeId > ' + commonCodeId);
        Savepoint sp;
        try {
            List<Opportunity> listOpp = new List<Opportunity>();
            Set<Id> setOppIds = new Set<Id>();
            for (DonationDetailWrapper obj : listDonationDetails) {
                setOppIds.add(obj.Id);
            }
            listOpp = [
                    SELECT Id, Amount
                    FROM Opportunity
                    WHERE Id = :setOppIds
            ];
            Map<String, Object> mapPaymentInfo = new Map<String, Object>();
            String isSuccess = '';
            Map<String, Object> mapResult = new Map<String, Object>();
            //카드 즉시 결제
            if (mandateDetails.PaymentMethod == 'Card' && mandateDetails.isNew == 'true') {
                Integer payAmount = Integer.valueOf(totalAmount);
                System.debug('payAmount > ' + payAmount);
                System.debug('mandateDetails.EncrypteAccountOrCardNumber > ' + mandateDetails.EncrypteAccountOrCardNumber);
                System.debug('mandateDetails.yyyymm > ' + mandateDetails.yyyymm);
                System.debug('mandateDetails.ResidentRegistrationNumber > ' + mandateDetails.ResidentRegistrationNumber);
                System.debug('commonCodeId > ' + commonCodeId);
                String expiryVal = mandateDetails.yyyymm;
                KOR_PAYM_UTIL.PaymentCardRequestWrapper reqBody = new KOR_PAYM_UTIL.PaymentCardRequestWrapper();
                reqBody.ordr_idxx = 'PCARD' + Datetime.now().format('yyyyMMddHHmmssSSS');
                reqBody.amount = payAmount;
                reqBody.card_mny = payAmount;
                reqBody.good_name = '일시후원금';
                if (!String.isBlank(expiryVal) && expiryVal.length() == 6) {
                    reqBody.card_expiry = expiryVal.substring(2);
                } else {
                    reqBody.card_expiry = expiryVal;
                }
                reqBody.card_no = mandateDetails.EncrypteAccountOrCardNumber;
                reqBody.card_taxno = mandateDetails.ResidentRegistrationNumber;
                reqBody.good_cd = '일시후원금';
                //reqBody.buyr_name = ''; todo 어떤 값을 넣을지 확인 필요
                //reqBody.buyr_mail = '';
                //reqBody.buyr_tel2 = '';
                mapResult = KOR_PAYM_UTIL.doPaymentCard(reqBody);
                isSuccess = String.valueOf(mapResult.get('isSuccess'));
            //카드 빌키 결제
            } else if (mandateDetails.PaymentMethod == 'Card' && mandateDetails.isNew == 'false') {
                Integer payAmount = Integer.valueOf(totalAmount);
                System.debug('payAmount > ' + payAmount);
                KOR_PAYM_UTIL.PaymentCardRequestWrapper reqBody = new KOR_PAYM_UTIL.PaymentCardRequestWrapper();
                reqBody.ordr_idxx = 'PCARD' + Datetime.now().format('yyyyMMddHHmmssSSS');
                reqBody.amount = payAmount;
                reqBody.card_mny = payAmount;
                reqBody.good_name = '일시후원금';
                //reqBody.buyr_name = ''; todo 어떤 값을 넣을지 확인 필요
                //reqBody.buyr_mail = '';
                //reqBody.buyr_tel2 = '';
                reqBody.bt_batch_key = mandateDetails.CardToken;
                mapResult = KOR_PAYM_UTIL.doPaymentCardBatchkey(reqBody);
                isSuccess = String.valueOf(mapResult.get('isSuccess'));
            } else if(mandateDetails.PaymentMethod == 'Naver Pay') {
                Integer payAmount = Integer.valueOf(totalAmount);
                System.debug('mandateDetails.CardToken > ' + mandateDetails.CardToken);

                KOR_PAYM_UTIL.PaymentNaverPayRequestWrapper reqBody = new KOR_PAYM_UTIL.PaymentNaverPayRequestWrapper();
                reqBody.recurrentId = mandateDetails.CardToken;
                reqBody.totalPayAmount = payAmount;
                reqBody.taxScopeAmount = 0;
                reqBody.taxExScopeAmount = payAmount;
                reqBody.productName = '일시후원금';
                reqBody.merchantPayId = 'PNPAYBK' + Datetime.now().format('yyyyMMddHHmmssSSS');
                reqBody.merchantUserId = reqBody.merchantPayId;
                mapResult = KOR_PAYM_UTIL.doPaymentNaverPay(reqBody);
                System.debug('mapResult > ' + mapResult);
                //todo 결제코드 수정하기
                isSuccess = String.valueOf(mapResult.get('isSuccess'));
            } else if (mandateDetails.PaymentMethod == 'CMS') {
            }
            // 결제가 성공 했을 때
            //Savepoint 설정
            sp = Database.setSavepoint();
            KOR_Billing_Deposit_Master__c objBillingDepositBDM = new KOR_Billing_Deposit_Master__c();
            Id strBDMBillingDeposit = Schema.SObjectType.KOR_Billing_Deposit_Master__c.getRecordTypeInfosByDeveloperName().get('KOR_Billing_Deposit').getRecordTypeId();
            if (isSuccess == 'true') {
                objBillingDepositBDM.RecordTypeId = strBDMBillingDeposit;
                objBillingDepositBDM.KOR_Status__c = 'Paid';
                objBillingDepositBDM.Contact__c = contactId;
                objBillingDepositBDM.KOR_Billing_Date__c = Date.today();
                objBillingDepositBDM.KOR_Billing_Amount__c = Decimal.valueOf(totalAmount);
                objBillingDepositBDM.KOR_Deposit_Date__c = Date.today();
                objBillingDepositBDM.KOR_Deposit_Amount__c = Decimal.valueOf(totalAmount);
                objBillingDepositBDM.Payment_Method__c = mandateDetails.PaymentMethod;
                if (mandateDetails.Id != null) {
                    objBillingDepositBDM.Mandate__c = mandateDetails.Id;
                }
                objBillingDepositBDM.KOR_Bank_Card_Name__c = commonCodeId != null ? commonCodeId : null;  //은행/카드사
                objBillingDepositBDM.KOR_Account_Card_Number__c = mandateDetails.EncrypteAccountOrCardNumber != null ? mandateDetails.EncrypteAccountOrCardNumber : null; //카드번호게좌번호
                objBillingDepositBDM.KOR_Bank_Card_Holder_Name__c = mandateDetails.HolderName != null ? mandateDetails.HolderName : null; //카드계좌소유주명
                objBillingDepositBDM.KOR_Resident_Registration_Number__c = mandateDetails.ResidentRegistrationNumber != null ? mandateDetails.ResidentRegistrationNumber : null; //생년월일 사업자번호
                if (mandateDetails.PaymentMethod == 'Card') {
                    objBillingDepositBDM.KOR_Kcp_Site_Code__c = mapResult.get('kcp_site_cd') != null ? String.valueOf(mapResult.get('kcp_site_cd')) : null;
                    objBillingDepositBDM.KOR_Card_Token__c = mandateDetails.CardToken != null ? mandateDetails.CardToken : null;
                    objBillingDepositBDM.KOR_Payment_Gateway__c = 'NHN KCP';
                    objBillingDepositBDM.KOR_Payment_Reference__c = mapResult.get('ordr_idxx') != null ? String.valueOf(mapResult.get('ordr_idxx')) : null;
                    objBillingDepositBDM.KOR_Approval_Number__c = mapResult.get('tno') != null ? String.valueOf(mapResult.get('tno')) : null;
                    objBillingDepositBDM.KOR_KCP_Approval_Number__c = mapResult.get('app_no') != null ? String.valueOf(mapResult.get('app_no')) : null;
                } else if (mandateDetails.PaymentMethod == 'Naver Pay') {
                    objBillingDepositBDM.KOR_Card_Token__c = mandateDetails.CardToken != null ? mandateDetails.CardToken : null;
                    objBillingDepositBDM.KOR_Payment_Reference__c = mapResult.get('merchantPayKey') != null ? String.valueOf(mapResult.get('merchantPayKey')) : null;
                    objBillingDepositBDM.KOR_Approval_Number__c = mapResult.get('paymentId') != null ? String.valueOf(mapResult.get('paymentId')) : null;
                    objBillingDepositBDM.KOR_KCP_Approval_Number__c = mapResult.get('payHistId') != null ? String.valueOf(mapResult.get('payHistId')) : null;
                    objBillingDepositBDM.KOR_Naver_Chain_Id__c = mapResult.get('chainId') != null ? String.valueOf(mapResult.get('chainId')) : null;
                }
                objBillingDepositBDM.KOR_Billing_Result_Description__c = '결제성공';
                objBillingDepositBDM.KOR_Billing_Result_Code__c = '0000';

                insert objBillingDepositBDM;
                //관련된 Payment Update
                if (listOpp.size() > 0) {
                    //Key : Donation Id, Value : OppPayment
                    Map<Id, npe01__OppPayment__c> mapPayments = new Map<Id, npe01__OppPayment__c>();
                    //최종업데이트하는 Payments
                    List<npe01__OppPayment__c> listUpdatePayment = new List<npe01__OppPayment__c>();
                    List<npe01__OppPayment__c> listPayment = [
                            SELECT Id, npe01__Opportunity__c, sescore__Status__c
                            FROM npe01__OppPayment__c
                            WHERE npe01__Opportunity__c = :setOppIds
                            AND (sescore__Status__c = 'Awaiting Payment' OR sescore__Status__c = 'Payment Failed')
                    ];
                    for (npe01__OppPayment__c obj : listPayment) {
                        mapPayments.put(obj.npe01__Opportunity__c, obj);
                    }
                    for (Opportunity obj : listOpp) {
                        npe01__OppPayment__c objPayment = new npe01__OppPayment__c();
                        if (mapPayments.get(obj.Id) != null) {
                            System.debug('mapPayments.get(obj.Id) > ' + mapPayments.get(obj.Id));
                            System.debug('mapPayments.get(obj.Id).Id > ' + mapPayments.get(obj.Id).Id);
                            objPayment.Id = mapPayments.get(obj.Id).Id;
                        } else {
                            objPayment = new npe01__OppPayment__c();
                            objPayment.KOR_Contact__c = contactId;
                            objPayment.npe01__Opportunity__c = obj.Id;
                            objPayment.npe01__Payment_Amount__c = obj.Amount;
                        }
                        objPayment.KOR_Billing_Deposit_Master__c = objBillingDepositBDM.Id;
                        objPayment.npe01__Payment_Date__c = Date.today();
                        objPayment.sescore__Status__c = 'Paid';
                        objPayment.npe01__Payment_Method__c = mandateDetails.PaymentMethod;
                        if (mandateDetails.Id != null) {
                            objPayment.sescore__Mandate__c = mandateDetails.Id;
                        }
                        objPayment.KOR_Bank_Card_Name__c = commonCodeId != null ? commonCodeId : null;  //은행/카드사
                        objPayment.KOR_Account_Card_Number__c = mandateDetails.EncrypteAccountOrCardNumber != null ? mandateDetails.EncrypteAccountOrCardNumber : null; //카드번호게좌번호
                        objPayment.sescore__Card_Number_Masked__c = mandateDetails.EncrypteAccountOrCardNumber != null ? mandateDetails.EncrypteAccountOrCardNumber.rightPad(4, '0') : '0000'; //카드번호게좌번호 뒷 4자리
                        objPayment.KOR_Bank_Card_Holder_Name__c = mandateDetails.HolderName != null ? mandateDetails.HolderName : null; //카드계좌소유주명
                        objPayment.KOR_Resident_Registration_Number__c = mandateDetails.ResidentRegistrationNumber != null ? mandateDetails.ResidentRegistrationNumber : null; //생년월일 사업자번호
                        if (mandateDetails.PaymentMethod == 'Card') {
                            objPayment.KOR_Kcp_Site_Code__c = mapResult.get('kcp_site_cd') != null ? String.valueOf(mapResult.get('kcp_site_cd')) : null;
                            objPayment.sescore__Card_Token__c = mandateDetails.CardToken != null ? mandateDetails.CardToken : null;
                            objPayment.sescore__Payment_Gateway__c = 'NHN KCP';
                            objPayment.sescore__Payment_Reference__c = mapResult.get('ordr_idxx') != null ? String.valueOf(mapResult.get('ordr_idxx')) : null;
                            objPayment.KOR_Approval_Number__c = mapResult.get('tno') != null ? String.valueOf(mapResult.get('tno')) : null;
                            objPayment.KOR_KCP_Approval_Number__c = mapResult.get('app_no') != null ? String.valueOf(mapResult.get('app_no')) : null;
                        } else if (mandateDetails.PaymentMethod == 'Naver Pay') {
                            objPayment.sescore__Card_Token__c = mandateDetails.CardToken != null ? mandateDetails.CardToken : null;
                            objPayment.sescore__Payment_Reference__c = mapResult.get('merchantPayKey') != null ? String.valueOf(mapResult.get('merchantPayKey')) : null;
                            objPayment.KOR_Approval_Number__c = mapResult.get('paymentId') != null ? String.valueOf(mapResult.get('paymentId')) : null;
                            objPayment.KOR_KCP_Approval_Number__c = mapResult.get('payHistId') != null ? String.valueOf(mapResult.get('payHistId')) : null;
                            objPayment.KOR_Naver_Chain_Id__c = mapResult.get('chainId') != null ? String.valueOf(mapResult.get('chainId')) : null;
                        }
                        objPayment.KOR_Billing_Result_Description__c = '결제성공';
                        objPayment.KOR_Billing_Result_Code__c = '0000';

                        listUpdatePayment.add(objPayment);
                    }
                    if (!listUpdatePayment.isEmpty()) {
                        upsert listUpdatePayment;
                    }
                    //신규 생성된 Opp 있는지 재구성
                    for (npe01__OppPayment__c obj : listUpdatePayment) {
                        mapPayments.put(obj.npe01__Opportunity__c, obj);
                    }
                    //후원금 생성------------------------------------------------------------------------------------------------------------------------------------
                    List<Opportunity> listUpdateGift = new List<Opportunity>();
                    for (Opportunity obj : listOpp) {
                        obj.KOR_Gift_Date__c = Date.today();
                        obj.StageName = 'Closed Won';
                        obj.sescore__Payment_Method__c = mandateDetails.PaymentMethod;
                        if (mandateDetails.Id != null) {
                            obj.sescore__Opportunity_Mandate__c = mandateDetails.Id;
                        }
                        obj.KOR_Bank_Card_Name__c = commonCodeId != null ? commonCodeId : null;  //은행/카드사
                        obj.KOR_Account_Card_Number__c = mandateDetails.EncrypteAccountOrCardNumber != null ? mandateDetails.EncrypteAccountOrCardNumber : null; //카드번호게좌번호
                        obj.sescore__Card_Number_Masked__c = mandateDetails.EncrypteAccountOrCardNumber != null ? mandateDetails.EncrypteAccountOrCardNumber.rightPad(4, '0') : '0000'; //카드번호게좌번호 뒷 4자리
                        obj.KOR_Bank_Card_Holder_Name__c = mandateDetails.HolderName != null ? mandateDetails.HolderName : null; //카드계좌소유주명
                        obj.KOR_Resident_Registration_Number__c = mandateDetails.ResidentRegistrationNumber != null ? mandateDetails.ResidentRegistrationNumber : null; //생년월일 사업자번호
                        if (mandateDetails.PaymentMethod == 'Card') {
                            obj.KOR_Kcp_Site_Code__c = mapResult.get('kcp_site_cd') != null ? String.valueOf(mapResult.get('kcp_site_cd')) : null;
                            obj.sescore__Card_Token__c = mandateDetails.CardToken != null ? mandateDetails.CardToken : null;
                            obj.sescore__Payment_Gateway__c = 'NHN KCP';
                            obj.sescore__Payment_Reference__c = mapResult.get('ordr_idxx') != null ? String.valueOf(mapResult.get('ordr_idxx')) : null;
                            obj.KOR_Approval_Number__c = mapResult.get('tno') != null ? String.valueOf(mapResult.get('tno')) : null;
                            obj.KOR_KCP_Approval_Number__c = mapResult.get('app_no') != null ? String.valueOf(mapResult.get('app_no')) : null;
                        } else if (mandateDetails.PaymentMethod == 'Naver Pay') {
                            obj.sescore__Card_Token__c = mandateDetails.CardToken != null ? mandateDetails.CardToken : null;
                            obj.sescore__Payment_Reference__c = mapResult.get('merchantPayKey') != null ? String.valueOf(mapResult.get('merchantPayKey')) : null;
                            obj.KOR_Approval_Number__c = mapResult.get('paymentId') != null ? String.valueOf(mapResult.get('paymentId')) : null;
                            obj.KOR_KCP_Approval_Number__c = mapResult.get('payHistId') != null ? String.valueOf(mapResult.get('payHistId')) : null;
                            obj.KOR_Naver_Chain_Id__c = mapResult.get('chainId') != null ? String.valueOf(mapResult.get('chainId')) : null;
                        }
                        obj.KOR_Closed_Won_Payment__c = mapPayments.get(obj.Id).Id;
                        obj.KOR_Billing_Result_Description__c = '결제성공';
                        obj.KOR_Billing_Result_Code__c = '0000';
                        listUpdateGift.add(obj);
                    }
                    if (!listUpdateGift.isEmpty()) {
                        update listUpdateGift;
                    }
                }
            } else if (isSuccess != 'true') {
                Database.rollback(sp);
                resultMsg = 'error^||^결제에 실패했습니다. 실패사유 : ' + String.valueOf(mapResult.get('failReason'));
            }

        } catch (Exception e) {
            resultMsg = 'error^||^결제에 실패했습니다. 실패사유 : ' + e.getMessage() + ' ' + e.getLineNumber();
            System.debug('실패: (' + e.getMessage() + ')' + e.getLineNumber());
        }
        System.debug('test');
        return resultMsg;
    }
    public class MandateDetailWrapper {
        @AuraEnabled public String Id;                      // Mandate Id
        @AuraEnabled public String BankOrCardName;          // 은행/카드사 이름
        @AuraEnabled public String BankOrCardNameId;        // 은행/카드사 Id
        @AuraEnabled public String HolderName;              // 계좌/카드 소유자명
        @AuraEnabled public String AccountOrCardNumber;     // 계좌/카드 번호
        @AuraEnabled public String ResidentRegistrationNumber; //주민등록번호/사업자번호
        @AuraEnabled public String EvidencePath;            // 증빙 파일 경로
        @AuraEnabled public String CardToken;               // 카드 배치 키
        @AuraEnabled public String PaymentMethod;           // 결제 방식 (CMS/카드)
        @AuraEnabled public String ImmediateEvidencePath;   // (즉시) 증빙파일 경로
        @AuraEnabled public Datetime ImmediateConsentDateTime;// (즉시) 동의 일시
        @AuraEnabled public String ImmediateCMSKey;         // (즉시) 계좌 결제 키
        @AuraEnabled public String ImmediateCMSMemberId;    // (즉시) 회원 키
        @AuraEnabled public String MandateLabel;            // 라디오 라벨용 텍스트
        @AuraEnabled public String isNew;
        @AuraEnabled public String EncrypteAccountOrCardNumber; // 암호화 계좌/카드 번호
        @AuraEnabled public String yyyymm; //카드 유효기간(일시)
        public MandateDetailWrapper() { }
        public MandateDetailWrapper(sescore__Mandate__c obj) {
            this.Id                      = obj.Id;
            this.BankOrCardName          = obj.KOR_Bank_Card_Name__r != null ? obj.KOR_Bank_Card_Name__r.Name : '';
            this.BankOrCardNameId        = obj.KOR_Bank_Card_Name__c;
            this.HolderName              = obj.KOR_Bank_Card_Holder_Name__c;
            this.AccountOrCardNumber     = obj.KOR_Account_Card_Number__c;
            this.ResidentRegistrationNumber = obj.KOR_Resident_Registration_Number__c;
            this.EvidencePath            = obj.KOR_Evidence_Path__c;
            this.CardToken               = obj.sescore__Card_Token__c;
            this.PaymentMethod           = obj.sescore__Payment_Method__c;
            this.ImmediateEvidencePath   = obj.KOR_Immediate_CMS_Evidence_Path__c;
            this.ImmediateConsentDateTime= obj.KOR_Immediate_CMS_Consent_DateTime__c != null ? Datetime.valueOf(obj.KOR_Immediate_CMS_Consent_DateTime__c) : null;
            this.ImmediateCMSKey         = obj.KOR_Immediate_CMS_Key__c;
            this.yyyymm                  = obj.KOR_Card_Expiry__c;
            this.ImmediateCMSMemberId    = obj.KOR_Immediate_CMS_Member_Id__c;//KOR_Account_Card_Number__c
            //String bankDesc = obj.KOR_Bank_Card_Name__r != null ? obj.KOR_Bank_Card_Name__r.KOR_Description__c : '';
            this.MandateLabel = obj.KOR_fm_Sub_Name3__c;
            this.isNew = 'false';
        }
    }
    public class DataWrapper {
        @AuraEnabled public String objectApiName;
        @AuraEnabled public Date dateFrom; // 조회 시작일자
        @AuraEnabled public Date dateTo;   // 조회 종료일자
        @AuraEnabled public String contactId; //후원자 Id
        @AuraEnabled public String recordId;
        @AuraEnabled public String accountId; //HouseHold Id
        @AuraEnabled public String campaignId; //캠페인
        @AuraEnabled public String sponsorshipTypeId;//후원 종류
        @AuraEnabled public Decimal recurringAmount; //약정 금액
        //@AuraEnabled public Date expectedDate; // 입금 예정일

    }
    public class DonationDetailWrapper {
        @AuraEnabled public String Id; // Donation Id
        @AuraEnabled public String Name; // Donation Name
        @AuraEnabled public String ContactId; //Contact Id
        @AuraEnabled public String PledgeName; //후원금 이름
        @AuraEnabled public String PledgeStage; //후원 상태
        @AuraEnabled public Date   CloseDate;  //원청구일자
        @AuraEnabled public Date   GiftDate;  //실결제일자
        @AuraEnabled public String DonationId; //후원금 Id
        @AuraEnabled public String StageName;       //후원금 상태
        @AuraEnabled public String StageNameLabel;  //후원금 Label
        @AuraEnabled public String BillingResultCode; //청구결과코드
        @AuraEnabled public String BillingResultDescription; //청구결과설명
        @AuraEnabled public String CampaignName; //캠페인 이름
        @AuraEnabled public Decimal Amount; //결제금액
        @AuraEnabled public String PaymentMethod; //결제방식
        @AuraEnabled public String PaymentMethodtolabel; //결제방식 라벨명
        @AuraEnabled public String BankCardName; // 은행/카드사 이름
        @AuraEnabled public String BankCardId; // 은행/카드사 Id
        @AuraEnabled public String Reference; // 주문번호
        @AuraEnabled public String ApprovalNumber; //승인번호
        @AuraEnabled public String Type; //후원금 유형
        @AuraEnabled public Date AskDate; //원청구일
        @AuraEnabled public String BankCardHolderName; //예금주/카드소유자명
        @AuraEnabled public String AccountCardNumber; //계좌/카드번호 KOR_Account_Card_Number__c
        @AuraEnabled public String ResidentRegistrationNumber; //생년월일/사업자번호 KOR_Resident_Registration_Number__c
        @AuraEnabled public String CardToken; // 카드 토큰 sescore__Card_Token__c
        @AuraEnabled public String ClosedWonPayment; //결제된 결제이력
        //
        public DonationDetailWrapper() {
        }
        public DonationDetailWrapper(Opportunity objDonation) {
            this.ContactId                 = objDonation.ContactId;
            this.Id                        = objDonation.Id;
            this.Name                      = objDonation.Name;
            this.PledgeName                = objDonation.npe03__Recurring_Donation__r.Name;
            this.PledgeStage               = objDonation.npe03__Recurring_Donation__r.sescore__Stage__c;
            this.CloseDate                 = objDonation.CloseDate;
            this.GiftDate                  = objDonation.KOR_Gift_Date__c;
            this.DonationId                = objDonation.Id;
            this.StageName                 = objDonation.StageName;
            this.ClosedWonPayment          = objDonation.KOR_Closed_Won_Payment__c;
            if(this.StageName != null) {
                this.StageNameLabel = String.valueOf(objDonation.get('StageNameLabel'));
            }
            this.BillingResultCode         = objDonation.KOR_Billing_Result_Code__c;
            this.BillingResultDescription  = objDonation.KOR_Billing_Result_Description__c;
            this.CampaignName              = objDonation.Campaign.Name;
            this.Amount                    = objDonation.Amount;
            System.debug(objDonation.sescore__Payment_Method__c);
            this.PaymentMethod             = objDonation.sescore__Payment_Method__c;
            System.debug('String.valueOf(objDonation.get(\'PaymentMethodtolabel\') > ' + String.valueOf(objDonation.get('PaymentMethodtolabel')));
            if(this.PaymentMethod != null) {
                this.PaymentMethodtolabel = String.valueOf(objDonation.get('PaymentMethodtolabel'));
            }

            this.BankCardName              = objDonation.KOR_Bank_Card_Name__r.Name;
            this.BankCardId                = objDonation.KOR_Bank_Card_Name__c;
            this.Reference                 = objDonation.sescore__Payment_Reference__c;
            this.ApprovalNumber            = objDonation.KOR_Approval_Number__c;
            this.Type                      = objDonation.Type;
            this.AskDate                   = objDonation.npsp__Ask_Date__c;
            this.BankCardHolderName        = objDonation.KOR_Bank_Card_Holder_Name__c;
            this.AccountCardNumber         = objDonation.KOR_Account_Card_Number__c;
            this.ResidentRegistrationNumber= objDonation.KOR_Resident_Registration_Number__c;
            this.CardToken                 = objDonation.sescore__Card_Token__c;
        }
    }
}