import { mount } from 'svelte';
import '../app.css';
import Radice from './Radice.svelte';

export default mount(Radice, { target: document.getElementById('felpe') });
