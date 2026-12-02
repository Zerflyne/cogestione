import { mount } from 'svelte';
import '../app.css';
import Ingresso from './Ingresso.svelte';

export default mount(Ingresso, { target: document.getElementById('ingresso') });
