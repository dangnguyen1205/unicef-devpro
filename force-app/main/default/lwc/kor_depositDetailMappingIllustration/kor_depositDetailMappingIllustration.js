import { LightningElement, api } from 'lwc';

// templates
import desert from './templates/desert.html';

export default class Kor_depositDetailMappingIllustration extends LightningElement {
    @api header = '';
    @api message = '';

    render() {
        return desert;
    }
}