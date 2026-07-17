/************************************************************************************
 * File Name   		: KOR_IF_VirtualAccount_Deposit
 * Author	  		: sj.Kang
 * Date				: 2025-09-02
 * Tester	  		: 
 * Description 		: KCP 가상계좌 입금처리 진행
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
 *  1.0      2025-09-02        sj.Kang            Create
 * **********************************************************************************/
@RestResource(UrlMapping='/UNICEF/KCP/virtualAccountDeposit')
global without sharing class KOR_IF_VirtualAccount_Deposit {

    global class virtualAccountDepositInfo {
        public String site_cd;
        public String tno;
        public String order_no;
        public String account;
        public String ipgm_mnyx;
        public String tx_cd;
        public String op_cd;
        public String bank_code;
        public String ipgm_name;
        public String remitter;
        public String totl_mnyx;
        public String ipgm_time;
        public String tx_tm;
        public String noti_id;
        public String case_a_no;
        public String cash_no;
    }
    global class Output {
        public String result;
    }


    @HttpPost
    global static Output doPost() {
        Output outputParam = new Output();
        RestRequest request = RestContext.request;
        String requestBody = request.requestBody.toString();
        virtualAccountDepositInfo depositInfo = (virtualAccountDepositInfo)JSON.deserialize(requestBody, virtualAccountDepositInfo.class);
        System.debug('depositInfo  > ' + depositInfo);

        //step 1. 기존 입금되었는지 확인 진행
        List<KOR_Virtual_Account_Deposit__c> listVAccountAlreadyDeposit = [
                SELECT Id
                FROM KOR_Virtual_Account_Deposit__c
                WHERE KOR_Transaction_Number__c =: depositInfo.tno
        ];
        //step 1-1. 이미 입금되어있으면 중복 방지 Return 진행
        if(listVAccountAlreadyDeposit.size() > 0) {
            outputParam.result = '0000';
            return outputParam;
        }

        //step 2. 입금처리 선 진행
        String bankId = searchBankId(depositInfo.bank_code);
        Datetime bankProcessDT = parseYYYYMMddHHmmss(depositInfo.tx_tm);
        Datetime depositProcessDT = parseYYYYMMddHHmmss(depositInfo.ipgm_time);

        KOR_Virtual_Account_Deposit__c objVAccountDeposit = new KOR_Virtual_Account_Deposit__c();
        objVAccountDeposit.KOR_Bank_Code__c = depositInfo.bank_code;
        objVAccountDeposit.KOR_Bank_Name__c = bankId != null ? bankId : null;
        objVAccountDeposit.KOR_Bank_Process_Datetime__c = bankProcessDT != null ? bankProcessDT : null ;
        System.debug('KOR_Bank_Process_Datetime > ' + objVAccountDeposit.KOR_Bank_Process_Datetime__c);
        objVAccountDeposit.KOR_Deposit_Amount__c = Decimal.valueOf(depositInfo.ipgm_mnyx);
        objVAccountDeposit.KOR_Deposit_Datetime__c = depositProcessDT != null ? depositProcessDT : null;
        objVAccountDeposit.KOR_Depositor_Name__c = depositInfo.remitter;
        objVAccountDeposit.KOR_Noti_Id__c = depositInfo.noti_id;
        //todo (입금 완료: 50, 재전송: 01, 취소: 13) 상태값 관리가 필요함
        objVAccountDeposit.Notification_Status__c = depositInfo.op_cd;
        objVAccountDeposit.KOR_Order_Name__c = depositInfo.ipgm_name;
        objVAccountDeposit.KOR_Order_Number__c = depositInfo.order_no;
        objVAccountDeposit.KOR_Site_Code__c = depositInfo.site_cd;
        objVAccountDeposit.KOR_Transaction_Number__c = depositInfo.tno;
        objVAccountDeposit.KOR_Virtual_Account_Number__c = depositInfo.account;
        objVAccountDeposit.KOR_Description__c = '';

        //step 3. (고정식 일때만,) 입금 이후 Contact, 가상계좌 매핑
        List<KOR_Virtual_Account__c> listVirtualAccounts = new List<KOR_Virtual_Account__c>();
        listVirtualAccounts = [
                SELECT Id,KOR_Contact__c, KOR_Virtual_Account_Number__c
                FROM   KOR_Virtual_Account__c
                WHERE  KOR_Virtual_Account_Number__c =: depositInfo.account
        ];
        if(!listVirtualAccounts.isEmpty()) {
            objVAccountDeposit.KOR_Description__c += '후원자를 매핑하였습니다.';
            objVAccountDeposit.KOR_Contact__c = listVirtualAccounts[0].KOR_Contact__c;
            objVAccountDeposit.KOR_Virtual_Account__c = listVirtualAccounts[0].Id;
        }

        //step 4. 가상계좌 입금내역 생성
        // 각각 상황마다 생성 BDM 이 생성되었으면 아래와 상관없이 '0000' 을 리턴하여도됨.
        try {
            //step 5. 입금 대기중인 BDM 찾아서 매핑 및 입금처리
            List<KOR_Billing_Deposit_Master__c> listBDM = new List<KOR_Billing_Deposit_Master__c>();
            listBDM = [
                    SELECT Id, KOR_Billing_Amount__c
                    FROM KOR_Billing_Deposit_Master__c
                    WHERE KOR_Virtual_Account_Number__c = :depositInfo.account
                    AND KOR_Status__c = 'Pending'
                    AND Payment_Method__c = 'VAccount'
            ];
            if (listBDM.size() > 1) {
                objVAccountDeposit.KOR_Description__c += '입금대기중인 청구입금마스터가 2개 이상입니다.';
                insert objVAccountDeposit;
                outputParam.result = '0000';
                return outputParam;

            } if (listBDM.size() < 1) {
                objVAccountDeposit.KOR_Description__c += '입금 대기중인 후원금이 없습니다. .';
                insert objVAccountDeposit;
                outputParam.result = '0000';
                return outputParam;
            } if (listBDM.size() == 1) {
                KOR_Billing_Deposit_Master__c objBDM = listBDM[0];
                if (objBDM.KOR_Billing_Amount__c != objVAccountDeposit.KOR_Deposit_Amount__c) {
                    objVAccountDeposit.KOR_Description__c += '입금금액이 요청금액과 다릅니다. ' + objBDM.Id;
                    insert objVAccountDeposit;
                    outputParam.result = '0000';
                    return outputParam;
                }

                objVAccountDeposit.KOR_Description__c += ' 청구 입금 마스터를 매핑하였습니다. ' + objBDM.Id;
                insert objVAccountDeposit;
                objBDM.KOR_Virtual_Account_Deposit__c = objVAccountDeposit.Id;
                objBDM.KOR_Deposit_Date__c = Date.today();
                objBDM.KOR_Deposit_Amount__c = objVAccountDeposit.KOR_Deposit_Amount__c;
                objBDM.KOR_Status__c = 'Paid';
                objBDM.KOR_Kcp_Site_Code__c = objVAccountDeposit.KOR_Site_Code__c;
                objBDM.KOR_Payment_Gateway__c = 'NHN KCP';
                objBDM.KOR_Payment_Reference__c = objVAccountDeposit.KOR_Order_Number__c;
                objBDM.KOR_Approval_Number__c = objVAccountDeposit.KOR_Transaction_Number__c;
                objBDM.KOR_Billing_Result_Description__c = '결제성공';
                objBDM.KOR_Billing_Result_Code__c = '0000';
                update objBDM;
                List<npe01__OppPayment__c> listPayment = new List<npe01__OppPayment__c>();
                //최종업데이트하는 Payments
                List<npe01__OppPayment__c> listUpdatePayment = new List<npe01__OppPayment__c>();
                List<Opportunity> listUpdateOpportunities = new List<Opportunity>();
                listPayment = [
                        SELECT Id, npe01__Opportunity__c
                        FROM npe01__OppPayment__c
                        WHERE KOR_Billing_Deposit_Master__c = :objBDM.Id
                        AND sescore__Status__c = 'Pending'
                        AND npe01__Opportunity__r.StageName = 'Pending'
                ];
                if(listPayment.isEmpty()) {
                    objVAccountDeposit.KOR_Description__c += ' Gift 매핑에 실패하였습니다. 데이터를 확인하세요. ';
                    update objVAccountDeposit;
                    outputParam.result = '0000';
                    return outputParam;
                }
                for(npe01__OppPayment__c objPayment : listPayment) {
                    objPayment.sescore__Status__c = 'Paid';
                    objPayment.sescore__Transaction_Date__c = Date.today();
                    objPayment.sescore__Payment_Gateway__c = 'NHN KCP';
                    objPayment.KOR_Approval_Number__c = objVAccountDeposit.KOR_Transaction_Number__c;
                    objPayment.sescore__Payment_Reference__c = objVAccountDeposit.KOR_Order_Number__c;
                    objPayment.KOR_Kcp_Site_Code__c = objVAccountDeposit.KOR_Site_Code__c;
                    objPayment.KOR_Billing_Result_Description__c = '결제성공';
                    objPayment.KOR_Billing_Result_Code__c = '0000';
                    listUpdatePayment.add(objPayment);

                    Opportunity objOpp = new Opportunity();
                    objOpp.KOR_Closed_Won_Payment__c = objPayment.Id;
                    objOpp.Id = objPayment.npe01__Opportunity__c;
                    objOpp.KOR_Gift_Date__c = Date.today();
                    objOpp.StageName = 'Closed Won';
                    objOpp.KOR_Kcp_Site_Code__c = objVAccountDeposit.KOR_Site_Code__c;
                    objOpp.sescore__Payment_Gateway__c = 'NHM KCP';
                    objOpp.sescore__Payment_Reference__c = objVAccountDeposit.KOR_Order_Number__c;
                    objOpp.KOR_Approval_Number__c = objVAccountDeposit.KOR_Transaction_Number__c;
                    objOpp.KOR_Billing_Result_Description__c = '결제성공';
                    objOpp.KOR_Billing_Result_Code__c = '0000';
                    listUpdateOpportunities.add(objOpp);
                }
                if(!listUpdatePayment.isEmpty()) {
                    update listUpdatePayment;
                }
                if(!listUpdateOpportunities.isEmpty()) {
                    update listUpdateOpportunities;
                }

            }

            outputParam.result = '0000';
            return outputParam;
        } catch(Exception e) {
            //step 6. 이슈있을 때 예외처리
            System.debug('Exception :: ' + e.getMessage());
            System.debug('Exception line :: ' + e.getLineNumber());
            objVAccountDeposit.KOR_Description__c = objVAccountDeposit.KOR_Description__c +
                    '처리 중 예외 발생 : Exception :: ' + e.getMessage() + ' Exception line :: ' + e.getLineNumber();

            update objVAccountDeposit;


            outputParam.result = '0000';
            return outputParam;
        }
    }

    public static String searchBankId (String bank_code) {
        String bankCode = 'BK' + bank_code;
        String bankId;
        if(bank_code == null) {
            return null;
        }
        List<KOR_Common_Code__c> listCommonCode = [
                SELECT Id
                FROM   KOR_Common_Code__c
                WHERE  KOR_Type__c = 'BankCode'
                AND    KOR_KCPCode__c =: bankCode
        ];
        if(!listCommonCode.isEmpty()) {
            bankId = listCommonCode[0].Id;
        }
        System.debug('bankId > ' + bankId);
        return bankId;
    }

    /**
     * @description 문자열(yyyyMMddHHmmss)을 Salesforce Datetime으로 변환
     * @param strDateTime (예: "20240521120000")
     * @return Datetime (예: 2024-05-21 12:00:00)
     */
    public static Datetime parseYYYYMMddHHmmss(String strDateTime) {
        if (String.isBlank(strDateTime) || strDateTime.length() != 14) {
            return null;
        }
        try {
            String formatted = strDateTime.substring(0,4) + '-' +  // yyyy
                    strDateTime.substring(4,6) + '-' +  // MM
                    strDateTime.substring(6,8) + ' ' +  // dd
                    strDateTime.substring(8,10) + ':' + // HH
                    strDateTime.substring(10,12) + ':' +// mm
                    strDateTime.substring(12,14);       // ss

            return Datetime.valueOf(formatted);
        } catch (Exception e) {
            System.debug('Date parsing failed: ' + e.getMessage());
            return null;
        }
    }
    //todo homepage Interface Logic add
    //todo Bulk Action
    /*
    * KOR_IF_VirtualAccount_Deposit.createWait_VA_BDM('006JO00000DCA8zYAH', '1111222233334444', 1004, null);
    *
    * */
    public static void createWait_VA_BDM (String pDonationId, String pVirtualAccountNo, Decimal pAmount, String VAId) {

        List<Opportunity> listOpp = new List<Opportunity>();
        listOpp =[
                SELECT Id,ContactId
                FROM Opportunity
                WHERE Id =: pDonationId
        ];

        Opportunity targetOpp = listOpp[0];
        Id strBDMBillingDeposit = Schema.SObjectType.KOR_Billing_Deposit_Master__c.getRecordTypeInfosByDeveloperName().get('KOR_Billing_Deposit').getRecordTypeId();
        KOR_Billing_Deposit_Master__c objBDM = new KOR_Billing_Deposit_Master__c();
        objBDM.RecordTypeId = strBDMBillingDeposit;
        objBDM.Contact__c = targetOpp.ContactId;
        objBDM.KOR_Status__c = 'Pending';
        objBDM.KOR_Billing_Amount__c = pAmount; // must same Opp Amount!
        objBDM.KOR_Billing_Date__c = Date.today();
        objBDM.Payment_Method__c = 'VAccount';
        objBDM.KOR_Virtual_Account_Number__c = pVirtualAccountNo;
        objBDM.KOR_VA_Expiration_Date__c = Date.today().addMonths(1); //todo Real Date change
        //todo Fixed VA add...
        insert objBDM;

        npe01__OppPayment__c objPayment = new npe01__OppPayment__c();
        objPayment.KOR_Contact__c = targetOpp.ContactId;
        objPayment.npe01__Opportunity__c = targetOpp.Id;
        objPayment.npe01__Payment_Amount__c = pAmount;
        objPayment.KOR_Billing_Deposit_Master__c = objBDM.Id;
        objPayment.npe01__Payment_Date__c = Date.today();
        objPayment.sescore__Status__c = 'Pending';
        objPayment.npe01__Payment_Method__c = 'VAccount';
        objPayment.KOR_Virtual_Account_Number__c = pVirtualAccountNo;
        objPayment.KOR_VA_Expiration_Date__c = Date.today().addMonths(1); //todo Real Date change
        insert objPayment;

        targetOpp.sescore__Payment_Method__c = 'VAccount';
        targetOpp.StageName = 'Pending';
        targetOpp.KOR_Virtual_Account_Number__c = pVirtualAccountNo;
        targetOpp.KOR_VA_Expiration_Date__c = Date.today().addMonths(1); //todo Real Date change
        update targetOpp;
    }


}