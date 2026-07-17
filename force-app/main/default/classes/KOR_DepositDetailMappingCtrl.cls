/**
 * @description : controller for LWC.kor_depositDetailMapping
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Sep-24-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Sep-24-2025     thanhdang.nguyen@daeunextier.com    created
 */
public without sharing class KOR_DepositDetailMappingCtrl {

    private static final String OPPORTUNITY_STAGE_CLOSE_WON                     = 'Closed Won';
    private static final String BILLING_DEPOSIT_RECTYPE_DEVNAME                 = 'KOR_Billing_Deposit';
    private static final String BILLING_DEPOSIT_STATUS_PAID                     = 'Paid';
    private static final String PAYMENT_STATUS_PAID                             = 'Paid';
    private static final String PAYMENT_STATUS_AWAITING                         = 'Awaiting Payment';
    private static final String PAYMENT_METHOD_UNICEF_ACCOUNT                   = 'Deposit Unicef Account';
    private static final String IF_DEPOSIT_BANKHIST_PROCESS                     = 'IF_DEPOSIT_BANKHIST_PROCESS';

    @AuraEnabled
    public static void doDeposit(Id giftId, String giftKey, String sfToken) {
        try {
            // update current opportunity
            List<Opportunity> opportunities = [SELECT Id
                                                ,npsp__Primary_Contact__c
                                                ,npsp__Primary_Contact__r.sescore__Supporter_Id__c
                                                ,Amount
                                                ,sescore__Payment_Method__c
                                                FROM Opportunity
                                                WHERE Id = :giftId LIMIT 1];
            opportunities[0].KOR_Gift_Date__c                   = Date.today();
            opportunities[0].StageName                          = OPPORTUNITY_STAGE_CLOSE_WON;
            opportunities[0].sescore__Payment_Method__c         = PAYMENT_METHOD_UNICEF_ACCOUNT;
            opportunities[0].sescore__Opportunity_Mandate__c    = null;
            update opportunities[0];

            // create billing deposit master
            KOR_Billing_Deposit_Master__c billingDepositMaster = new KOR_Billing_Deposit_Master__c();
            Id billingDepositRecordTypeId = Schema.SObjectType.KOR_Billing_Deposit_Master__c.getRecordTypeInfosByDeveloperName().get(BILLING_DEPOSIT_RECTYPE_DEVNAME).getRecordTypeId();

            billingDepositMaster.RecordTypeId           = billingDepositRecordTypeId;
            billingDepositMaster.KOR_Status__c          = BILLING_DEPOSIT_STATUS_PAID;
            billingDepositMaster.Contact__c             = opportunities[0].npsp__Primary_Contact__c;
            billingDepositMaster.KOR_Billing_Date__c    = Date.today();
            billingDepositMaster.KOR_Deposit_Date__c    = Date.today();
            billingDepositMaster.KOR_Billing_Amount__c  = opportunities[0].Amount;
            billingDepositMaster.KOR_Deposit_Amount__c  = opportunities[0].Amount;
            billingDepositMaster.Payment_Method__c      = opportunities[0].sescore__Payment_Method__c;
            insert billingDepositMaster;

            // update payments
            npe01__OppPayment__c payment = new npe01__OppPayment__c();
            List<npe01__OppPayment__c> relatedPayments = [SELECT Id
                                                        FROM npe01__OppPayment__c
                                                        WHERE npe01__Opportunity__c = :opportunities[0].Id
                                                            AND sescore__Status__c = :PAYMENT_STATUS_AWAITING
                                                        LIMIT 1];

            payment.Id = !relatedPayments.isEmpty() ? relatedPayments[0].Id : null;
            payment.KOR_Contact__c                      = opportunities[0].npsp__Primary_Contact__c;
            payment.KOR_Billing_Deposit_Master__c       = billingDepositMaster.Id;
            payment.npe01__Payment_Amount__c            = opportunities[0].Amount;
            payment.npe01__Payment_Date__c              = Date.today();
            payment.sescore__Status__c                  = PAYMENT_STATUS_PAID;
            payment.npe01__Payment_Method__c            = opportunities[0].sescore__Payment_Method__c;
            payment.sescore__Mandate__c                 = null;
            upsert payment;

            processBankhistDeposit(opportunities[0], giftKey, sfToken);

        } catch (Exception e) {
            throw new KOR_DepositDetailMappingCtrlException(e.getMessage(), e);
        }
    }

    @AuraEnabled
    public static List<Opportunity> searchOpportunity(String donationId) {
        List<Opportunity> opportunities = [SELECT Id
                                            ,Name
                                            ,npe03__Recurring_Donation__r.Name
                                            ,KOR_Gift_Date__c
                                            ,CloseDate
                                            ,npsp__Primary_Contact__r.Name
                                            ,Amount
                                            ,toLabel(StageName)
                                            ,KOR_Billing_Result_Code__c
                                            ,Campaign.Name
                                        FROM Opportunity
                                        WHERE KOR_Donation_Id__c = :donationId
                                        LIMIT 1];
        return opportunities;

    }

    private static String getOpportunityDetailURL(String opportunityId) {
        return URL.getOrgDomainUrl().toExternalForm() + '/' + opportunityId;
    }

    /**
     * @description : process bank deposit
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-21-2025
     * @param       :
     * @return      :
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-21-2025     thanhdang.nguyen@daeunextier.com    created
    */
    public static void processBankhistDeposit(Opportunity opportunity, String giftKey, String sfToken) {
        // init request wrapper
        BankhistProcessRequestWrapper requestWrapper    = new BankhistProcessRequestWrapper();
        requestWrapper.indata0                          = opportunity.npsp__Primary_Contact__r.sescore__Supporter_Id__c;
        requestWrapper.indata1                          = 'D001';
        requestWrapper.indata2                          = 'EM24A';
        requestWrapper.indata3                          = 'FG06';
        requestWrapper.indata4                          = String.valueOf(Date.today());
        requestWrapper.indata5                          = String.valueOf(opportunity.Amount);
        requestWrapper.indata6                          = 'G02';
        requestWrapper.odr_type                         = '5';
        requestWrapper.tseq                             = giftKey;
        requestWrapper.jnx                              = '0';
        requestWrapper.sfToken                          = sfToken;
        requestWrapper.giftURL                          = getOpportunityDetailURL(opportunity.Id);

        try {
            String jsonBody = JSON.serialize(requestWrapper);
            System.enqueueJob(new KOR_ProcessBankhistQueueable(jsonBody, IF_DEPOSIT_BANKHIST_PROCESS));

            // if (response.getStatusCode() != 200) {
            //     System.debug('thanhdang ' + response.getStatusCode());
            //     System.debug('thanhdang ' + response.getBody());
            // }

            // callout fail
            // if (response.getStatusCode() != 200) {
            //     cancelResult.put('isSuccess', false);
            //     cancelResult.put('message', response.getBody());

            // // callout success
            // } else {
            //     if (responseWrapper.containsKey('HTTP_STATUS_CODE') && responseWrapper.get('HTTP_STATUS_CODE') != '200') {
            //         responseWrapper = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(responseWrapper.get('result')));
            //     }

            //     String cancelResultCode = String.valueOf(responseWrapper.get('code'));

            //     // canceling fail
            //     if (!cancelResultCode.equalsIgnoreCase(NAVERPAY_CANCELING_SUCCESS_CODE)) {
            //         cancelResult.put('isSuccess', false);
            //         cancelResult.put('message', responseWrapper.get('message'));

            //     // canceling success
            //     } else {
            //         String bodyJson = JSON.serialize(responseWrapper.get('body'));
            //         NaverPayCancelingResponseWrapper responseSuccessBodyWrapper = (NaverPayCancelingResponseWrapper) JSON.deserialize(bodyJson, NaverPayCancelingResponseWrapper.class);
            //     }
            // }
        } catch (Exception e) {
            throw e;
        }
    }

    /**
     * request wrapper of IF_DEPOSIT_BANKHIST_PROCESS
     */
    public class BankhistProcessRequestWrapper {
        public String indata0;
        public String indata1;
        public String indata2;
        public String indata3;
        public String indata4;
        public String indata5;
        public String indata6;
        public String odr_type;
        public String tseq;
        public String jnx;
        public String sfToken;
        public String giftURL;

        // public Map<String, List<String>> generateRequestParam() {
        //     Map<String, List<String>> generateRequestParam = new Map<String, List<String>>();
        //     generateRequestParam.put('indata0',         new List<String>{ this.indata0 });
        //     generateRequestParam.put('indata1',         new List<String>{ this.indata1 });
        //     generateRequestParam.put('indata2',         new List<String>{ this.indata2 });
        //     generateRequestParam.put('indata3',         new List<String>{ this.indata3 });
        //     generateRequestParam.put('indata4',         new List<String>{ this.indata4 });
        //     generateRequestParam.put('indata5',         new List<String>{ this.indata5 });
        //     generateRequestParam.put('indata6',         new List<String>{ this.indata6 });
        //     generateRequestParam.put('odr_type',        new List<String>{ this.odr_type });
        //     generateRequestParam.put('tseq',            new List<String>{ this.tseq });
        //     generateRequestParam.put('jnx',             new List<String>{ this.jnx });

        //     return generateRequestParam;
        // }
    }

    /**
     * custom exception
     */
    public class KOR_DepositDetailMappingCtrlException extends Exception {}
}


// String bodyJSON = JSON.serialize(new Map<String, Object>{
//     'url' => 'http://httpbin.org/get',
//     // 'url' => 'http://uiistest.unicef.kr/uiis/accounting/bankhist_process1.asp?indata0=1000084&indata1=D001&indata2=EM24A&indata3=FG06&indata4=2025-10-22&indata5=20000.00&indata6=G02&odr_type=5&tseq=336550&jnx=0',
//     'method' => 'POST'
// });