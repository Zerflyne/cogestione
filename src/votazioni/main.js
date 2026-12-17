import { mount } from 'svelte';
import '../app.css';
import Votazioni from './Votazioni.svelte';

export default mount(Votazioni, { target: document.getElementById('votazioni') });
