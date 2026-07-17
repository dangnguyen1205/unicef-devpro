declare module "@salesforce/apex/KOR_PAYM_PayCancelRefundController.getInitData" {
  export default function getInitData(param: {recordId: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_PAYM_PayCancelRefundController.getDonationList" {
  export default function getDonationList(param: {contactId: any, targetObject: any, recordId: any, dateFrom: any, dateTo: any, strType: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_PAYM_PayCancelRefundController.getAccountMandateInfo" {
  export default function getAccountMandateInfo(param: {contactId: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_PAYM_PayCancelRefundController.requestCancelRefund" {
  export default function requestCancelRefund(param: {mapRefundPaymentInfo: any, listSelected: any, isFinancialRefund: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_PAYM_PayCancelRefundController.getMandateList" {
  export default function getMandateList(param: {contactId: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_PAYM_PayCancelRefundController.doPayment" {
  export default function doPayment(param: {contactId: any, listSelected: any, selectedMandate: any, totalAmount: any, commonCodeId: any}): Promise<any>;
}
