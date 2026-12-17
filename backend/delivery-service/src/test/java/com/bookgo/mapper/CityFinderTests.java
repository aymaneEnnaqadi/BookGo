package com.bookgo.mapper;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;

class CityFinderTests {

	@ParameterizedTest
	@CsvSource(delimiter = '|', textBlock = """
			12, rue Ibn Batouta, Fès             | Fès
			El Menzah, RABAT                     | Rabat
			Agdal, 10090 Rabat.                  | Rabat
			4, bd Zerktouni, Casablanca, Maroc   | Casablanca
			Hay Salam, sale                      | Salé
			Quartier Industriel, Beni-Mellal     | Béni Mellal
			شارع محمد الخامس، الدار البيضاء      | Casablanca
			Marrakech                            | Marrakech
			""")
	void findsTheCityAtTheEnd(String address, String city) {
		assertThat(CityFinder.find(address)).isEqualTo(city);
	}

	/** In doubt, the driver sees no city rather than a part of the address. */
	@ParameterizedTest
	@ValueSource(strings = { "12 rue de Rabat", "Rabat, 12 rue Ibn Batouta", "12, rue Ibn Batouta", "Maroc", ", ,",
			"Appartement 4, chez Salma" })
	void givesNothingInDoubt(String address) {
		assertThat(CityFinder.find(address)).isNull();
	}

}
