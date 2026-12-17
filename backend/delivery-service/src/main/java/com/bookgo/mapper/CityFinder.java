package com.bookgo.mapper;

import java.text.Normalizer;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * Finds the city at the end of an address typed by a member, for drivers who must not see the address. Only names of
 * this list can come out: a street or a house number is never shown by mistake.
 */
final class CityFinder {

	private static final Map<String, String> CITIES = new HashMap<>();

	static {
		add("Casablanca", "Casa", "الدار البيضاء");
		add("Rabat", "الرباط");
		add("Salé", "سلا");
		add("Témara", "تمارة");
		add("Fès", "Fez", "فاس");
		add("Meknès", "مكناس");
		add("Marrakech", "Marrakesh", "مراكش");
		add("Tanger", "Tangier", "طنجة");
		add("Tétouan", "تطوان");
		add("Agadir", "أكادير");
		add("Oujda", "وجدة");
		add("Kénitra", "القنيطرة");
		add("Mohammédia", "المحمدية");
		add("El Jadida", "الجديدة");
		add("Safi", "آسفي");
		add("Essaouira", "الصويرة");
		add("Béni Mellal", "بني ملال");
		add("Khouribga", "خريبكة");
		add("Settat", "سطات");
		add("Berrechid", "برشيد");
		add("Nador", "الناظور");
		add("Al Hoceïma", "الحسيمة");
		add("Taza", "تازة");
		add("Larache", "العرائش");
		add("Khémisset", "الخميسات");
		add("Errachidia", "الرشيدية");
		add("Ouarzazate", "ورزازات");
		add("Taroudant", "تارودانت");
		add("Tiznit", "تيزنيت");
		add("Guelmim", "كلميم");
		add("Laâyoune", "العيون");
		add("Dakhla", "الداخلة");
		add("Ifrane", "إفران");
		add("Chefchaouen", "شفشاون");
		add("Berkane", "بركان");
		add("Skhirat", "الصخيرات");
		add("Bouskoura", "بوسكورة");
	}

	private CityFinder() {
	}

	/** Null when the last part of the address is not a known city. */
	static String find(String address) {
		for (String part : List.of(address.split("[,،\\n]")).reversed()) {
			String name = simplify(part);
			if (!name.isEmpty() && !name.equals("maroc") && !name.equals("المغرب")) {
				return CITIES.get(name);
			}
		}
		return null;
	}

	private static void add(String city, String... otherNames) {
		CITIES.put(simplify(city), city);
		for (String name : otherNames) {
			CITIES.put(simplify(name), city);
		}
	}

	/** « 30000 Fès. » gives « fes »: no accent, digit or sign, so a postal code does not matter. */
	private static String simplify(String text) {
		return Normalizer.normalize(text, Normalizer.Form.NFD)
			.replaceAll("\\p{M}", "")
			.replaceAll("[^\\p{L}]+", " ")
			.strip()
			.toLowerCase(Locale.ROOT);
	}

}
