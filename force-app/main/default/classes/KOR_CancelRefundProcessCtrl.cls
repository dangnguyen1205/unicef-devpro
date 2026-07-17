/**
 * @description : controller for LWC.kor_cancelRefundProcess
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Jul-23-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Jul-23-2025     thanhdang.nguyen@daeunextier.com    created
 */
public with sharing class KOR_CancelRefundProcessCtrl {

    private static final List<String> CANCEL_TYPE   = new List<String>{'Cancel-Credit Card', 'Cancel-Naver Pay', 'Cancel-Virtual Account'};
    private static final String REFUND_CMS          = 'Refund-CMS(EB31)';
    private static final String REFUND_ACCOUNT      = 'Refund-Account Deposit';

    private static final String COMPLETE_REFUND     = 'Complete Refund';
    private static final String FAIL_REFUND         = 'Failed Refund';
    private static final String WAITING_EB31        = 'Waiting EB31';

    private static final String CANCEL_SUCCESS          = '결제 취소가 성공 되었습니다';
    private static final String CANCEL_FAIL             = '결제 취소가 실패하였습니다. 실패사유:';
    private static final String REFUND_CMS_SUCCESS      = '계좌 환불 리스트에 포함되어, 다음 환불일자에 환불 진행 예정입니다';
    private static final String REFUND_ACCOUNT_SUCCESS  = '후원금 상태가 환불 완료로 변경 되었습니다.';

    private static final String ERROR_MSG_CANCELING_AMOUNT_EXCEED_PAYMENT_AMOUNT  = '결제 금액보다 취소금액이 많은 상태.';
    private static final String ERROR_MSG_MISSING_NAVER_CHAIN_ID  = 'Naver Chain ID가 없습니다.';
    private static final String ERROR_MSG_MISSING_CLIENT_ID_OR_SECRET  = 'client ID 또는 client secret가 없습니다.';

    private static final String IS_SUCCESS  = 'isSuccess';
    private static final String MESSAGE  = 'message';



    /**
     * @description : make cancelRefund process
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-23-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Jul-23-2025     thanhdang.nguyen@daeunextier.com    created
    */
    @AuraEnabled
    public static Map<String, Object> handleCancelRefundProcess(String billingId, String reasonInputValue,  String cancelRefundType) {
        try {
            Set<Id> relatedDonationIdSet = new Set<Id>();
            Set<Id> relatedBillingIdSet = new Set<Id>();
            List<Opportunity> relatedDonations;                             // related donations
            KOR_Billing_Deposit_Master__c originalBillingDepositMaster;     // original paid billing master

            KOR_Billing_Deposit_Master__c billingDepositMaster  =   [SELECT Id
                                                                        ,KOR_Naver_Chain_Id__c
                                                                        ,KOR_CancelRefund_Completion_Date__c
                                                                        ,KOR_Cancel_Approval_Number__c
                                                                        ,KOR_CancelRefund_Result_Description__c
                                                                        ,KOR_CancelRefund_Result_Code__c
                                                                        ,KOR_CancelRefund_Amount__c
                                                                        ,KOR_Approval_Number__c
                                                                        ,KOR_Refund_VA_Depositer__c
                                                                        ,KOR_Refund_VA_Bank_Code__r.KOR_KCPCode__c
                                                                        ,KOR_Refund_VA_Bank_Acocunt__c
                                                                        ,(SELECT Id
                                                                            ,KOR_CancelRefund_Amount__c
                                                                            ,KOR_CancelRefund_Completion_Date__c
                                                                            ,KOR_Kcp_Site_Code__c
                                                                            ,npe01__Opportunity__c
                                                                            ,npsp__OriginalPayment__r.KOR_Billing_Deposit_Master__c
                                                                        FROM Payments__r)
                                                                        ,KOR_Paid_Billing_Depoist_Master__r.KOR_fm_Total_Deposit_Amount__c
                                                                        ,KOR_Paid_Billing_Depoist_Master__r.KOR_Approval_Number__c
                                                                        ,KOR_Paid_Billing_Depoist_Master__r.KOR_Kcp_Site_Code__c
                                                                        ,KOR_Paid_Billing_Depoist_Master__r.KOR_Bank_Card_Holder_Name__c
                                                                        ,KOR_Paid_Billing_Depoist_Master__r.KOR_Card_Number_Encrypted__c
                                                                        ,KOR_Paid_Billing_Depoist_Master__r.KOR_Virtual_Account_Noti_Id__c
                                                                    FROM KOR_Billing_Deposit_Master__c
                                                                    WHERE Id = :billingId
                                                                    LIMIT 1];

            for (npe01__OppPayment__c payment : billingDepositMaster.Payments__r) {
                relatedDonationIdSet.add(payment.npe01__Opportunity__c);
                relatedBillingIdSet.add(payment.npsp__OriginalPayment__r.KOR_Billing_Deposit_Master__c);
            }

            // retrieve list of related donations
            relatedDonations = [SELECT Id, StageName, KOR_CancelRefund_Completion_Date__c FROM Opportunity WHERE Id IN :relatedDonationIdSet];
            // retrieve original billing masters
            Map<Id, KOR_Billing_Deposit_Master__c> originalBillingDepositMastersMap = new Map<Id, KOR_Billing_Deposit_Master__c>([SELECT Id, KOR_Total_CancelRefund_Amount__c FROM KOR_Billing_Deposit_Master__c WHERE Id IN :relatedBillingIdSet]);

            for (KOR_Billing_Deposit_Master__c oppty : originalBillingDepositMastersMap.values()) {
                oppty.KOR_Total_CancelRefund_Amount__c = oppty.KOR_Total_CancelRefund_Amount__c != null ?
                                                        oppty.KOR_Total_CancelRefund_Amount__c
                                                        :
                                                        0;
            }

            Boolean isSuccess               = false;
            String resultMessage            = '';
            String status                   = '';
            String cancelApprovalNumber     = '';
            Map<String, Object> cancelResult;

            // cancel type
            if (CANCEL_TYPE.contains(cancelRefundType)) {

                // when cancel credit card
                if (cancelRefundType.equals('Cancel-Credit Card')) {
                    cancelResult    = cancelCreditCard(billingDepositMaster, reasonInputValue);
                    cancelApprovalNumber                = String.valueOf(cancelResult.get('mod_pcan_seq_no'));

                // when cancel naver pay
                } else if (cancelRefundType.equals('Cancel-Naver Pay')) {
                    cancelResult    = cancelNaverPay(billingDepositMaster, reasonInputValue);
                }

                // when cancel virtual pay
                else if (cancelRefundType.equals('Cancel-Virtual Account')) {
                    cancelResult    = cancelVirtualAccount(billingDepositMaster, reasonInputValue);
                }

                isSuccess                           = Boolean.valueOf(cancelResult.get(IS_SUCCESS));
                resultMessage                       = String.valueOf(cancelResult.get(MESSAGE));
                status                              = isSuccess ? COMPLETE_REFUND : FAIL_REFUND;

            // refund-cms type
            } else if (cancelRefundType.equals(REFUND_CMS)) {
                isSuccess = true;
                resultMessage = REFUND_CMS_SUCCESS;
                status = WAITING_EB31;

            // refund-account type
            } else if (cancelRefundType.equals(REFUND_ACCOUNT)) {
                isSuccess = true;
                resultMessage = REFUND_ACCOUNT_SUCCESS;
                status = COMPLETE_REFUND;
            }

            if (isSuccess) {
                // update cancel/refund billing master
                billingDepositMaster.KOR_CancelRefund_Approval_Reason__c    = reasonInputValue;
                billingDepositMaster.KOR_CancelRefund_Approval_User__c      = UserInfo.getUserId();
                billingDepositMaster.KOR_Status__c                          = status;
                billingDepositMaster.KOR_CancelRefund_Completion_Date__c    = cancelRefundType.equals(REFUND_CMS) ? billingDepositMaster.KOR_CancelRefund_Completion_Date__c : Date.today();
                billingDepositMaster.KOR_Cancel_Approval_Number__c          = cancelApprovalNumber;

                // update payments
                for (npe01__OppPayment__c payment : billingDepositMaster.Payments__r) {
                    payment.KOR_CancelRefund_Approval_Reason__c     = reasonInputValue;
                    payment.KOR_CancelRefund_Approval_User__c       = UserInfo.getUserId();
                    payment.sescore__Status__c                      = status;
                    payment.KOR_CancelRefund_Result_Code__c         = billingDepositMaster.KOR_CancelRefund_Result_Code__c;
                    payment.KOR_Cancel_Approval_Number__c           = billingDepositMaster.KOR_Cancel_Approval_Number__c;
                    payment.KOR_CancelRefund_Result_Description__c  = billingDepositMaster.KOR_CancelRefund_Result_Description__c;
                    payment.KOR_CancelRefund_Completion_Date__c     = cancelRefundType.equals(REFUND_CMS) ? payment.KOR_CancelRefund_Completion_Date__c : Date.today();
                    payment.KOR_Cancel_Approval_Number__c           = cancelApprovalNumber;

                    // count total cancel amount
                    Decimal paymentAmount = payment.KOR_CancelRefund_Amount__c == null ? 0 : payment.KOR_CancelRefund_Amount__c;
                    KOR_Billing_Deposit_Master__c donation = originalBillingDepositMastersMap.get(payment.npsp__OriginalPayment__r.KOR_Billing_Deposit_Master__c);
                    donation.KOR_Total_CancelRefund_Amount__c += paymentAmount;
                    donation.KOR_Cancel_Approval_Number__c = cancelApprovalNumber;
                }

                // update donations
                for (Opportunity donation : relatedDonations) {
                    donation.KOR_CancelRefund_Approval_Reason__c        = reasonInputValue;
                    donation.KOR_CancelRefund_Approval_User__c          = UserInfo.getUserId();
                    donation.StageName                                  = cancelRefundType.equals(REFUND_CMS) ? donation.StageName : status;
                    donation.KOR_CancelRefund_Completion_Date__c        = cancelRefundType.equals(REFUND_CMS) ? donation.KOR_CancelRefund_Completion_Date__c : Date.today();
                    donation.KOR_CancelRefund_Result_Code__c            = billingDepositMaster.KOR_CancelRefund_Result_Code__c;
                    donation.KOR_Cancel_Approval_Number__c              = billingDepositMaster.KOR_Cancel_Approval_Number__c;
                    donation.KOR_CancelRefund_Result_Description__c     = billingDepositMaster.KOR_CancelRefund_Result_Description__c;
                    donation.KOR_Cancel_Approval_Number__c              = cancelApprovalNumber;
                }

                update billingDepositMaster;
                update originalBillingDepositMastersMap.values();
                update relatedDonations;
                update billingDepositMaster.Payments__r;
            }

            return new Map<String, Object>{
                'isSuccess'         => isSuccess,
                'resultMessage'     => resultMessage
            };
        } catch (Exception e) {
            throw new KOR_CancelRefundProcessException(e.getMessage(), e);
        }
    }

    /**
     * @description : cancel credit card - KCP
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-14-2025
     * @param       :
     * @return      :
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-14-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private static Map<String, Object> cancelCreditCard(KOR_Billing_Deposit_Master__c billingDepositMaster, String cancelReason) {
        Decimal cancelAmount = billingDepositMaster.KOR_CancelRefund_Amount__c;
        Decimal paymentAmount = billingDepositMaster.KOR_Paid_Billing_Depoist_Master__r.KOR_fm_Total_Deposit_Amount__c;

        // cancellation amount exceeds payment amount
        if (cancelAmount > paymentAmount) {
            throw new KOR_CancelRefundProcessException(ERROR_MSG_CANCELING_AMOUNT_EXCEED_PAYMENT_AMOUNT);
        }

        KOR_PAYM_UTIL.PaymentCancelRequestWrapper requestWrapper = new KOR_PAYM_UTIL.PaymentCancelRequestWrapper();
        requestWrapper.mod_desc = cancelReason;
        requestWrapper.tno      = billingDepositMaster.KOR_Paid_Billing_Depoist_Master__r.KOR_Approval_Number__c;
        requestWrapper.site_cd  = billingDepositMaster.KOR_Paid_Billing_Depoist_Master__r.KOR_Kcp_Site_Code__c;

        // full cancel
        if (cancelAmount == paymentAmount) {
            requestWrapper.mod_type = 'STSC';

        // partial cancel (cancelAmount < paymentAmount)
        } else {
            requestWrapper.mod_type = 'STPC';
            requestWrapper.mod_mny = String.valueOf(cancelAmount);
            requestWrapper.rem_mny = String.valueOf(paymentAmount);
        }

        // make request
        Map<String, Object> cancelResult = KOR_PAYM_UTIL.cancelPayment(requestWrapper);
        return cancelResult;
    }

    /**
     * @description : cancel naver pay - Naver Pay
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-20-2025
     * @param       :
     * @return      :
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-20-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private static Map<String, Object> cancelNaverPay(KOR_Billing_Deposit_Master__c billingDepositMaster, String cancelReason) {
        Decimal cancelAmount = billingDepositMaster.KOR_CancelRefund_Amount__c;
        Decimal remainAmount = billingDepositMaster.KOR_Paid_Billing_Depoist_Master__r.KOR_fm_Total_Deposit_Amount__c;

        // cancellation amount exceeds remain amount
        if (cancelAmount > remainAmount) {
            throw new KOR_CancelRefundProcessException(ERROR_MSG_CANCELING_AMOUNT_EXCEED_PAYMENT_AMOUNT);
        }

        if (String.isBlank(billingDepositMaster.KOR_Naver_Chain_Id__c)) {
            throw new KOR_CancelRefundProcessException(ERROR_MSG_MISSING_NAVER_CHAIN_ID);
        }

        List<Unicef_PaymentInfo__mdt> paymentInfoMdt = [SELECT KOR_Naver_Chain_Id__c
                                                            ,KOR_Naver_Client_Id__c
                                                            ,KOR_Naver_Client_Secret__c
                                                            ,KOR_Dev_Naver_Chain_Id__c
                                                            ,KOR_Dev_Naver_Client_Id__c
                                                            ,KOR_Dev_Naver_Client_Secret__c
                                                        FROM Unicef_PaymentInfo__mdt
                                                        WHERE KOR_Naver_Chain_Id__c = :billingDepositMaster.KOR_Naver_Chain_Id__c
                                                        LIMIT 1];
        if (paymentInfoMdt.isEmpty()
            || String.isBlank(paymentInfoMdt[0].KOR_Naver_Client_Id__c)
            || String.isBlank(paymentInfoMdt[0].KOR_Naver_Client_Secret__c)
            || String.isBlank(paymentInfoMdt[0].KOR_Dev_Naver_Client_Id__c)
            || String.isBlank(paymentInfoMdt[0].KOR_Dev_Naver_Client_Secret__c)) {

            throw new KOR_CancelRefundProcessException(ERROR_MSG_MISSING_CLIENT_ID_OR_SECRET);
        }

        KOR_PAYM_UTIL.NaverPayCancelingRequestWrapper requestWrapper = new KOR_PAYM_UTIL.NaverPayCancelingRequestWrapper();
        Boolean isSandbox = KOR_PAYM_UTIL.IS_SANDBOX;

        requestWrapper.xNaverClientId       = isSandbox ? paymentInfoMdt[0].KOR_Dev_Naver_Client_Id__c : paymentInfoMdt[0].KOR_Naver_Client_Id__c;
        requestWrapper.xNaverClientSecret   = isSandbox ? paymentInfoMdt[0].KOR_Dev_Naver_Client_Secret__c : paymentInfoMdt[0].KOR_Naver_Client_Secret__c;
        requestWrapper.xNaverPayChainId     = isSandbox ? paymentInfoMdt[0].KOR_Dev_Naver_Chain_Id__c : paymentInfoMdt[0].KOR_Naver_Chain_Id__c;

        requestWrapper.paymentId        = billingDepositMaster.KOR_Paid_Billing_Depoist_Master__r.KOR_Approval_Number__c;
        requestWrapper.cancelReason     = cancelReason;
        requestWrapper.cancelAmount     = String.valueOf(cancelAmount);
        requestWrapper.cancelRequester  = '2';
        requestWrapper.taxScopeAmount   = '0';                                  // donations are not taxable
        requestWrapper.taxExScopeAmount = String.valueOf(cancelAmount);         // all donations are tax-free

        // make request
        Map<String, Object> cancelResult = KOR_PAYM_UTIL.cancelNaverPay(requestWrapper);
        return cancelResult;
    }

    /**
     * @description : cancel virtual account deposit (fixed + one-time virtual account)
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Sep-05-2025
     * @param       :
     * @return      :
     * @modLogs:
        ver     date            author                              modification
        1.0     Sep-05-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private static Map<String, Object> cancelVirtualAccount(KOR_Billing_Deposit_Master__c billingDepositMaster, String cancelReason) {
        Decimal cancelAmount = billingDepositMaster.KOR_CancelRefund_Amount__c;
        Decimal paymentAmount = billingDepositMaster.KOR_Paid_Billing_Depoist_Master__r.KOR_fm_Total_Deposit_Amount__c;

        // cancellation amount exceeds payment amount
        if (cancelAmount > paymentAmount) {
            throw new KOR_CancelRefundProcessException(ERROR_MSG_CANCELING_AMOUNT_EXCEED_PAYMENT_AMOUNT);
        }

        KOR_PAYM_UTIL.VirtualAccountRefundRequestWrapper requestWrapper = new KOR_PAYM_UTIL.VirtualAccountRefundRequestWrapper();
        requestWrapper.site_cd                  = billingDepositMaster.KOR_Paid_Billing_Depoist_Master__r.KOR_Kcp_Site_Code__c;
        requestWrapper.tno                      = billingDepositMaster.KOR_Paid_Billing_Depoist_Master__r.KOR_Approval_Number__c;
        requestWrapper.mod_comp_type            = 'MDCP01';
        requestWrapper.mod_desc                 = cancelReason;
        requestWrapper.mod_depositor            = billingDepositMaster.KOR_Refund_VA_Depositer__c;
        requestWrapper.mod_bankcode             = billingDepositMaster.KOR_Refund_VA_Bank_Code__r.KOR_KCPCode__c;
        requestWrapper.mod_account              = billingDepositMaster.KOR_Refund_VA_Bank_Acocunt__c;

        // full cancel
        if (cancelAmount == paymentAmount) {
            requestWrapper.mod_type = 'STHD';
            requestWrapper.mod_sub_type = 'MDSC00';

        // partial cancel (cancelAmount < paymentAmount)
        } else {
            requestWrapper.mod_type             = 'STPD';
            requestWrapper.mod_sub_type         = 'MDSC03';
            requestWrapper.mod_mny              = String.valueOf(cancelAmount);
            requestWrapper.rem_mny              = String.valueOf(paymentAmount);
        }

        // type fixed virtual account refund (not one-time)
        if (String.isNotBlank(billingDepositMaster.KOR_Paid_Billing_Depoist_Master__r.KOR_Virtual_Account_Noti_Id__c)) {
            requestWrapper.vcnt_tx_id = billingDepositMaster.KOR_Paid_Billing_Depoist_Master__r.KOR_Virtual_Account_Noti_Id__c;
        }

        Map<String, Object> refundResult = KOR_PAYM_UTIL.refundVirtualAccount(requestWrapper);
        return refundResult;
    }

    /**
     * custom exception
     */
    public class KOR_CancelRefundProcessException extends Exception {}
}