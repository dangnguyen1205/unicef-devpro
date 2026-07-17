import { LightningElement, wire } from 'lwc';
import { CurrentPageReference }   from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';

export default class KOR_Certificate_Print extends LightningElement {
    quickActionAPIName = '';
    //
    hideTemplate = false;
    
    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {

        if (currentPageReference.type === 'standard__quickAction') {
            const quickActionPath = currentPageReference.attributes.apiName; // e.g., Opportunity.My_Quick_Action
            this.quickActionAPIName = quickActionPath.split('.')[1]; // Extracts "My_Quick_Action"
            let url = '';
            let style = 'width=800, height=1166, resizable=yes';
            let popupName = ''; // 25.08.05 팝업 분리용, 박호연 선임 추가

            console.log('this.quickActionAPIName : ', this.quickActionAPIName);
            switch (this.quickActionAPIName) {
                case 'KOR_Certificate_Serial_Number_Print' :
                    url = '/apex/KOR_CertificateSerialNumber_Print';
                    popupName = 'serialPrintWindow';
                    break;
                case 'KOR_Certificate_Corporate_License' :
                    url = '/apex/KOR_CertificateCoporateLicense_Print';
                    style = 'width=555, height=801, resizable=yes';
                    popupName = 'licensePrintWindow';
                    break;
            }
//            window.open(url, 'newWindow', style);
            // 25.08.05 팝업 이름 분리, 박호연 선임 추가
            window.open(url, popupName, style);

//            this.closeModal();
            // 템플릿 안 보이게 + 모달 자동 닫기
            // 25.07.31 박호연 선임 수정
                this.hideTemplate = true;
                setTimeout(() => {
                    this.dispatchEvent(new CloseActionScreenEvent());
                }, 10);
        }

        console.log('this.quickActionAPIName : ', this.quickActionAPIName);
    }

//    closeModal () {
//        console.log('closeModal access');
//        this.dispatchEvent(new CloseActionScreenEvent());
//        console.log('closeModal finish');
//    }
}